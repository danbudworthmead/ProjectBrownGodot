"""Cuts the filmed shots together with the soundtrack and writes the trailer, using Blender's
video editor. Run by trailer.ps1. Writes screenshots/caught_short_trailer.mp4.
"""

import json
import os
import sys
import time

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import cut  # noqa: E402

SHOTS = os.path.abspath(os.path.join(HERE, "..", "..", "screenshots"))
FILMS = os.path.join(SHOTS, "trailer")
OUT = os.path.join(SHOTS, "caught_short_trailer.mp4")

scene = bpy.context.scene
render = scene.render
render.resolution_x, render.resolution_y, render.resolution_percentage = 1920, 1080, 100
render.fps, render.fps_base = cut.FPS, 1.0
# The films are finished pictures: nothing is to be done to their colours.
scene.display_settings.display_device = "sRGB"
scene.view_settings.view_transform = "Standard"
scene.sequencer_colorspace_settings.name = "sRGB"

strips = scene.sequence_editor_create().strips
for i, (shot, first, start, length) in enumerate(cut.timeline()):
    with open(os.path.join(FILMS, shot + ".json")) as f:
        begin = json.load(f)["begin"] + start
    strip = strips.new_movie(shot + str(i), os.path.join(FILMS, shot + ".avi"), 1 + i % 2, 1 + first - begin)
    if strip.frame_duration < begin + length:
        print("edit: %s is %d frames too short" % (shot, begin + length - strip.frame_duration))
    strip.left_handle = 1 + first
    strip.right_handle = 1 + first + length
strips.new_sound("soundtrack", os.path.join(FILMS, "soundtrack.wav"), 5, 1)


def fade(name, colour, points):
    """A sheet of colour over everything. points are (frame, alpha)."""
    sheet = strips.new_effect(name=name, type="COLOR", channel=4, frame_start=points[0][0], length=points[-1][0] - points[0][0] + 1)
    sheet.color = colour
    sheet.blend_type = "ALPHA_OVER"
    for frame, alpha in points:
        sheet.blend_alpha = alpha
        sheet.keyframe_insert("blend_alpha", frame=frame)


end = 1 + cut.total_frames()
badge = 1 + cut.timeline()[-1][1]
fade("in", (0, 0, 0), [(1, 1), (25, 0)])
fade("white", (1, 1, 1), [(badge - 14, 0), (badge, 1), (badge + 12, 0)])
fade("out", (0, 0, 0), [(end - 50, 0), (end - 38, 1), (end, 1)])
scene.frame_start, scene.frame_end = 1, end - 1

render.image_settings.media_type = "VIDEO"
render.image_settings.file_format = "FFMPEG"
video = render.ffmpeg
video.format = "MPEG4"
video.codec = "H264"
video.constant_rate_factor = "HIGH"
video.ffmpeg_preset = "GOOD"
video.gopsize = 60
video.audio_codec = "AAC"
video.audio_bitrate = 256
video.audio_mixrate = 48000
video.audio_channels = "STEREO"
render.filepath = OUT
render.use_file_extension = False

began = time.time()
bpy.ops.render.render(animation=True)
print("edit: wrote %s, %.1f s of film, %.0f MB, in %.0f s" % (
    OUT, (end - 1) / cut.FPS, os.path.getsize(OUT) / 1e6, time.time() - began))
