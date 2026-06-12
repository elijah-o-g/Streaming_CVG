#!/bin/bash
# =============================================================================
# TCPSinglePipelineReciever.sh — receive & display one TCP H.264 stream
# -----------------------------------------------------------------------------
# Part of Streaming_CVG (Raspberry Pi side). See ../README.md and ./README.md.
#
# Connects to a tcpserversink (TCPSinglePipelineSender.sh), de-packetizes the
# RTP-over-TCP H.264, decodes with avdec_h264, and shows it via autovideosink.
#
# EDIT BEFORE USE: set host=/port= to the sender's IP and port
# (172.17.140.56:5003 in the original lab setup).
# =============================================================================


export DISPLAY=:0

# Recieve pipeline
gst-launch-1.0 -vvvv tcpclientsrc host=172.17.140.56 port=5003 !\
application/x-rtp-stream,encoding-name=H264 ! rtpstreamdepay ! \
rtph264depay ! h264parse ! avdec_h264 ! autovideosink sync=false
