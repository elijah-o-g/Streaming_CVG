#!/bin/bash
# =============================================================================
# UDPSingleTransRec.sh — transmit one camera AND receive one stream (UDP)
# -----------------------------------------------------------------------------
# Part of Streaming_CVG (Raspberry Pi side). See ../README.md and ./README.md.
#
# Combines UDPSinglePipelineTransmit.sh + UDPSinglePipelineRecieve.sh in one
# script:
#   * raspivid -cs 1 (visible) -> H.264/RTP/UDP -> laptop :7001 (background)
#   * udpsrc :7002 -> rtph264depay -> decodebin -> autovideosink (foreground)
#
# EDIT BEFORE USE: set the udpsink host= to your laptop IP (172.17.140.56 in
# the original lab setup). Kills any running raspivid/gst-launch first.
# =============================================================================

pkill raspivid
pkill gst-launch-1.0

export DISPLAY=:0

raspivid -t 0 -n -w 640 -h 480 -fps 30 -b 2000000 -o - -cs 1 | \
gst-launch-1.0 -v fdsrc ! h264parse ! rtph264pay config-interval=10 pt=96 ! \
udpsink host=172.17.140.56 port=7001 & 

gst-launch-1.0 -v \
udpsrc port=7002 caps="application/x-rtp, encoding-name=H264, payload=96" ! \
rtph264depay ! \
h264parse ! \
decodebin ! \
videoconvert ! \
autovideosink sync=false
