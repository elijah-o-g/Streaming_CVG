#!/bin/bash
# =============================================================================
# UDPDualPipeline.sh — stream BOTH Pi cameras to the laptop, display results back
# -----------------------------------------------------------------------------
# Part of Streaming_CVG (Raspberry Pi side). See ../README.md and ./README.md.
#
# Primary streaming entry point for the dual-camera model:
#   * raspivid -cs 0 (IR)      -> H.264 -> RTP/UDP -> laptop :5000
#   * raspivid -cs 1 (visible) -> H.264 -> RTP/UDP -> laptop :5001
#   * receives the laptop's two processed streams on :5003 and :5004 and shows
#     them via the Pi hardware decoder (v4l2h264dec) -> autovideosink.
#
# EDIT BEFORE USE: replace the host=/address= IPs with your laptop and Pi IPs
#   (172.17.140.56 = laptop, 172.17.141.201 = this Pi in the original lab setup).
# NOTE: these receive ports (5003/5004) do not match the laptop send ports in
#   the dual-pipeline main.cpp (5002/5003) — reconcile them for your setup.
# Kills any running raspivid/gst-launch first to free the cameras.
# Run: chmod +x UDPDualPipeline.sh && ./UDPDualPipeline.sh
# =============================================================================

pkill raspivid
pkill gst-launch-1.0
export DISPLAY=:0

WIDTH=640
HEIGHT=480

# irCamera use Laptop IP address here
raspivid -t 0 -n -w 640 -h 480 -fps 30 -b 2000000 -o - -cs 0 | \
gst-launch-1.0 -v fdsrc ! h264parse ! rtph264pay config-interval=10 pt=96 ! \
udpsink host=172.17.140.56 port=5000 &

# visibleCamera
raspivid -t 0 -n -w 640 -h 480 -fps 30 -b 2000000 -o - -cs 1 | \
gst-launch-1.0 -v fdsrc ! h264parse ! rtph264pay config-interval=10 pt=96 ! \
udpsink host=172.17.140.56 port=5001 &

#gst-launch-1.0 v4l2src device=/dev/video0 ! video/x-raw,width=1920,height=1080,framerate=30/1,format=NV12 ! \
#v4l2h264enc extra-controls="controls,repeat_sequence_header=1" ! 'video/x-h264,level=(string)4.1,profile=(string)baseline' \
#! h264parse ! rtph264pay ! udpsink host=172.17.141.30 port=5000 &

#gst-launch-1.0 v4l2src device=/dev/video1 ! video/x-raw,width=1920,height=1080,framerate=30/1,format=NV12 ! \
#v4l2h264enc extra-controls="controls,repeat_sequence_header=1" ! 'video/x-h264,level=(string)4.1,profile=(string)baseline' \
#! h264parse ! rtph264pay ! udpsink host=172.17.141.30 port=5001 &


# Command to receive the stream use PI IP address here
# Streaming PI : 172.17.141.124
# irCameraPipeline
gst-launch-1.0 -v udpsrc address=172.17.141.201 port=5003 caps=application/x-rtp ! \
rtph264depay ! h264parse ! queue ! v4l2h264dec ! autovideosink sync=false &

# visibleCameraPipeline
gst-launch-1.0 -v udpsrc address=172.17.141.201 port=5004 caps=application/x-rtp ! \
rtph264depay ! h264parse ! queue ! v4l2h264dec ! autovideosink sync=false
