#!/bin/bash
# =============================================================================
# UDPSinglePipelineRecieve.sh — receive & display one UDP H.264 stream
# -----------------------------------------------------------------------------
# Part of Streaming_CVG. See ../README.md and ./README.md.
#
# Listens on UDP :7002 for an RTP/H.264 stream, de-packetizes, decodes
# (decodebin) and displays via autovideosink. Counterpart to
# UDPSinglePipelineTransmit.sh. Runs on whichever machine should display.
# =============================================================================

gst-launch-1.0 -v \
udpsrc port=7002 caps="application/x-rtp, encoding-name=H264, payload=96" ! \
rtph264depay ! \
h264parse ! \
decodebin ! \
videoconvert ! \
autovideosink sync=false

