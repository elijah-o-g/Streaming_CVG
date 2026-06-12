#!/bin/bash
# =============================================================================
# TCPSinglePipelineSender.sh — stream one V4L2 camera over TCP (Pi -> laptop)
# -----------------------------------------------------------------------------
# Part of Streaming_CVG (Raspberry Pi side). See ../README.md and ./README.md.
#
# Captures /dev/video1 (640x480@30), H.264-encodes with x264enc
# (zerolatency/ultrafast), RTP-stream-packetizes, and serves it over TCP with
# tcpserversink. Pair with TCPSinglePipelineReciever.sh on the other machine.
#
# EDIT BEFORE USE: set host= to the interface/IP that should accept the TCP
# connection (172.17.140.252 in the original lab setup) and port=5001.
# Kills any running raspivid/gst-launch first to free the device.
# =============================================================================

pkill raspivid
pkill gst-launch-1.0

export DISPLAY=:0

# Sender pipeline
# Use Laptop IP address at end

gst-launch-1.0 -vvvv v4l2src device=/dev/video1 ! \
video/x-raw,width=640,height=480,framerate=30/1 ! \
x264enc tune=zerolatency bitrate=512 speed-preset=ultrafast !\
h264parse ! rtph264pay config-interval=-1 ! rtpstreampay ! \
tcpserversink host=172.17.140.252 port=5001 

