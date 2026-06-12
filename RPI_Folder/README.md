# RPI_Folder — Raspberry Pi side

Everything that runs **on the Raspberry Pi** (CM4 on a CM4-IO-BASE-B carrier with two IMX219
cameras). See the [root README](../README.md) for the overall architecture and port topology.

There are two ways the Pi is used here:

1. **Thin streaming node** — the shell scripts capture the cameras with `raspivid` and
   stream H.264/RTP to the laptop, then receive and display the processed video. The laptop
   does the image fusion (`../LinuxFolder/`).
2. **Edge node** — `Mock CVG Program/` does the fusion on the Pi itself, no laptop required.

---

## Streaming scripts (`*.sh`)

> Each script `pkill`s any running `raspivid`/`gst-launch-1.0` to free the cameras, sets
> `DISPLAY=:0`, and uses **hardcoded IP addresses** you must edit for your network.
> `-cs 0` selects the IR camera, `-cs 1` the visible camera. Capture is 640×480 @ 30 fps.

| Script | Role | Transport | Notes |
|--------|------|-----------|-------|
| `UDPDualPipeline.sh` | Stream **both** cameras out + receive 2 processed streams back | UDP/RTP | The main streaming entry point. Out: laptop `:5000` (IR), `:5001` (visible). Back-in: `:5003`, `:5004`. |
| `UDPSinglePipelineTransmit.sh` | Stream **one** camera to laptop | UDP/RTP | Visible camera → laptop `:7001`. |
| `UDPSinglePipelineRecieve.sh` | Receive **one** stream and display | UDP/RTP | Listens on `:7002` → `autovideosink`. |
| `UDPSingleTransRec.sh` | Transmit + receive one stream (both halves) | UDP/RTP | `Transmit` + `Recieve` combined into one script. |
| `TCPSinglePipelineSender.sh` | Stream one V4L2 device over TCP | TCP | Uses `v4l2src /dev/video1` + `x264enc` + `tcpserversink`. |
| `TCPSinglePipelineReciever.sh` | Receive the TCP stream and display | TCP | `tcpclientsrc` + `avdec_h264` + `autovideosink`. |

**Run:**

```bash
chmod +x UDPDualPipeline.sh
./UDPDualPipeline.sh
```

### Pipeline anatomy (UDP dual, IR camera)

```text
raspivid -t 0 -n -w 640 -h 480 -fps 30 -b 2000000 -o - -cs 0   # capture → raw H.264 on stdout
  | gst-launch-1.0 fdsrc ! h264parse ! rtph264pay config-interval=10 pt=96 \
        ! udpsink host=<LAPTOP_IP> port=5000                    # RTP-packetize → UDP to laptop
```

The return path decodes with the Pi's hardware decoder (`v4l2h264dec`) into `autovideosink`.

---

## `Mock CVG Program/` — edge build

Self-contained Pi program that opens the IR camera through a `libcamerasrc` GStreamer pipeline
and runs the full fusion pipeline locally (CLAHE → Yen threshold → LUT remap → JET color-map →
display). See `singleCam.cpp`'s file header for the per-stage walkthrough.

| File | Purpose |
|------|---------|
| `singleCam.cpp` | Main edge program: capture, fuse, `imshow`. |
| `yen_threshold.{cpp,h}` | Yen automatic histogram threshold (GPL-v3, see file header). |
| `include/yen_threshold.h` | Duplicate header on the CMake include path. |
| `CMakeLists.txt` | Build script; links OpenCV + **WiringPi**. |
| `Uncovered/` | Reference stills of each pipeline stage (raw, cropped, warped, thresholded, colored). |
| `build/` | **Committed CMake build tree — should be git-ignored;** see root README. |

**Build & run:**

```bash
cd "Mock CVG Program"
cmake -S . -B build
cmake --build build
./build/MockCVGProgram        # ESC to quit
```

Requires OpenCV 4 (with GStreamer + libcamera support) and WiringPi installed on the Pi. The
absolute include paths in `CMakeLists.txt` point at a `/home/pi/...` developer layout — adjust
for yours.
