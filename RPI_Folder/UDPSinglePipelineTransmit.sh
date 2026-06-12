#!/bin/bash
# =============================================================================
# UDPSinglePipelineTransmit.sh — stream one camera to the laptop (UDP)
# -----------------------------------------------------------------------------
# Part of Streaming_CVG (Raspberry Pi side). See ../README.md and ./README.md.
#
# raspivid -cs 1 (visible camera, 640x480@30) -> raw H.264 -> gst-launch
# RTP-packetizes (pt=96) -> udpsink to the laptop on port 7001.
# Pair with UDPSinglePipelineRecieve.sh on the receiving machine.
#
# EDIT BEFORE USE: set udpsink host= to your laptop IP (172.17.140.56 in the
# original lab setup). Kills any running raspivid/gst-launch first.
# =============================================================================

pkill raspivid
pkill gst-launch-1.0

export DISPLAY=:0

raspivid -t 0 -n -w 640 -h 480 -fps 30 -b 2000000 -o - -cs 1 | \
gst-launch-1.0 -v fdsrc ! h264parse ! rtph264pay config-interval=10 pt=96 ! \
udpsink host=172.17.140.56 port=7001
