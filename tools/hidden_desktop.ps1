<#
.SYNOPSIS
Runs a program on a hidden Windows desktop, so its windows never appear on screen,
in the taskbar or take focus, and returns its output and exit code.

.DESCRIPTION
Dot-source this file to get Invoke-HiddenDesktop. The program is started on a
separate desktop (CreateDesktop + CreateProcess with lpDesktop) in the current
window station. That desktop is never switched to, so nothing is shown, but the
GPU still renders: Godot draws into its own viewport textures and the screenshot
script reads them back from there.

.EXAMPLE
. ./tools/hidden_desktop.ps1
Invoke-HiddenDesktop -FilePath C:\Godot\Godot_v4.8-stable_win64_console.exe -ArgumentList @("--path", ".", "--quit-after", "300")
#>

if (-not ("ProjectBrown.HiddenDesktop" -as [type])) {
	Add-Type -TypeDefinition @"
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
using Microsoft.Win32.SafeHandles;

namespace ProjectBrown {
public static class HiddenDesktop {
	[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
	struct STARTUPINFO {
		public int cb; public string lpReserved; public string lpDesktop; public string lpTitle;
		public int dwX, dwY, dwXSize, dwYSize, dwXCountChars, dwYCountChars, dwFillAttribute, dwFlags;
		public short wShowWindow, cbReserved2; public IntPtr lpReserved2;
		public IntPtr hStdInput, hStdOutput, hStdError;
	}
	[StructLayout(LayoutKind.Sequential)]
	struct PROCESS_INFORMATION { public IntPtr hProcess, hThread; public int dwProcessId, dwThreadId; }
	[StructLayout(LayoutKind.Sequential)]
	struct SECURITY_ATTRIBUTES { public int nLength; public IntPtr lpSecurityDescriptor; public bool bInheritHandle; }

	[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern IntPtr CreateDesktop(string name, IntPtr device, IntPtr devmode, int flags, uint access, IntPtr sa);
	[DllImport("user32.dll", SetLastError = true)]
	static extern bool CloseDesktop(IntPtr desktop);
	[DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
	static extern bool CreateProcess(string app, StringBuilder cmdLine, IntPtr procAttr, IntPtr threadAttr,
		bool inherit, uint flags, IntPtr env, string cwd, ref STARTUPINFO si, out PROCESS_INFORMATION pi);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool CreatePipe(out IntPtr read, out IntPtr write, ref SECURITY_ATTRIBUTES sa, int size);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool SetHandleInformation(IntPtr h, int mask, int flags);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool CloseHandle(IntPtr h);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern uint WaitForSingleObject(IntPtr h, uint ms);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool GetExitCodeProcess(IntPtr h, out int code);
	[DllImport("kernel32.dll", SetLastError = true)]
	static extern bool TerminateProcess(IntPtr h, int code);

	const uint GENERIC_ALL = 0x10000000;
	const int STARTF_USESTDHANDLES = 0x100;
	const uint CREATE_NO_WINDOW = 0x08000000;
	const int HANDLE_FLAG_INHERIT = 1;

	// Runs cmdLine on the named desktop (created if needed). Each output line is passed
	// to onLine as it arrives. Returns the exit code, or -1 if timeoutMs elapsed and
	// the process was killed.
	public static int Run(string desktopName, string cmdLine, string cwd, int timeoutMs, Action<string> onLine) {
		IntPtr desktop = CreateDesktop(desktopName, IntPtr.Zero, IntPtr.Zero, 0, GENERIC_ALL, IntPtr.Zero);
		if (desktop == IntPtr.Zero)
			throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(), "CreateDesktop failed");
		try {
			var sa = new SECURITY_ATTRIBUTES { nLength = Marshal.SizeOf(typeof(SECURITY_ATTRIBUTES)), bInheritHandle = true };
			IntPtr readEnd, writeEnd;
			if (!CreatePipe(out readEnd, out writeEnd, ref sa, 0))
				throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error(), "CreatePipe failed");
			SetHandleInformation(readEnd, HANDLE_FLAG_INHERIT, 0);

			var si = new STARTUPINFO();
			si.cb = Marshal.SizeOf(typeof(STARTUPINFO));
			si.lpDesktop = "WinSta0\\" + desktopName;
			si.dwFlags = STARTF_USESTDHANDLES;
			si.hStdOutput = writeEnd;
			si.hStdError = writeEnd;
			PROCESS_INFORMATION pi;
			bool ok = CreateProcess(null, new StringBuilder(cmdLine), IntPtr.Zero, IntPtr.Zero, true,
				CREATE_NO_WINDOW, IntPtr.Zero, cwd, ref si, out pi);
			int err = Marshal.GetLastWin32Error();
			CloseHandle(writeEnd);
			if (!ok) {
				CloseHandle(readEnd);
				throw new System.ComponentModel.Win32Exception(err, "CreateProcess failed: " + cmdLine);
			}
			CloseHandle(pi.hThread);

			// Kill the process if it overruns, which also ends the read loop below.
			bool timedOut = false;
			var watchdog = new Thread(() => {
				if (WaitForSingleObject(pi.hProcess, (uint)timeoutMs) != 0) { timedOut = true; TerminateProcess(pi.hProcess, -1); }
			});
			watchdog.IsBackground = true;
			watchdog.Start();

			using (var reader = new StreamReader(new FileStream(new SafeFileHandle(readEnd, true), FileAccess.Read), Encoding.UTF8)) {
				string line;
				while ((line = reader.ReadLine()) != null) onLine(line);
			}
			WaitForSingleObject(pi.hProcess, 0xFFFFFFFF);
			int code;
			GetExitCodeProcess(pi.hProcess, out code);
			CloseHandle(pi.hProcess);
			return timedOut ? -1 : code;
		} finally {
			CloseDesktop(desktop);
		}
	}
}
}
"@
}

# Quotes one argument for a Windows command line (CommandLineToArgvW rules).
function ConvertTo-CommandLineArg([string]$Arg) {
	if ($Arg -ne "" -and $Arg -notmatch '[\s"]') { return $Arg }
	$escaped = [regex]::Replace($Arg, '(\\*)"', '$1$1\"')
	$escaped = [regex]::Replace($escaped, '(\\+)$', '$1$1')
	return '"' + $escaped + '"'
}

function Invoke-HiddenDesktop {
	param(
		[Parameter(Mandatory)][string]$FilePath,
		[string[]]$ArgumentList = @(),
		[string]$WorkingDirectory = (Get-Location).Path,
		[int]$TimeoutSeconds = 300,
		[string]$DesktopName = "ProjectBrownHidden"
	)
	$cmdLine = (@($FilePath) + $ArgumentList | ForEach-Object { ConvertTo-CommandLineArg "$_" }) -join " "
	$lines = [System.Collections.Generic.List[string]]::new()
	$code = [ProjectBrown.HiddenDesktop]::Run($DesktopName, $cmdLine, $WorkingDirectory, $TimeoutSeconds * 1000,
		[Action[string]] { param($l) $lines.Add($l) })
	if ($code -eq -1) { $lines.Add("hidden_desktop: killed after $TimeoutSeconds s timeout") }
	$lines
	$global:LASTEXITCODE = $code
}
