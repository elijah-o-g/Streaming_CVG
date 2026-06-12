# Streaming_CVG

Dual-camera (infrared + visible-light) video streaming and image-fusion pipeline for a
head-mounted surgical-guidance prototype. A **Raspberry Pi** captures synchronized IR and
visible frames and streams them over the network to a **Linux laptop**, which fuses them
into a thermal/IR heat-map overlay aligned to the visible image and streams the result back
to the headset display.

> **CVG** = *Clinical Video Guidance* — the on-headset display program this codebase feeds.
> The project originates from UT Southwestern Biomedical Engineering ("BMEN") work; several
> paths and hostnames in the code reference lab machines (`utsw-bmen-laptop`) and two physical
> headsets ("clinical" and "streaming").

---

## Table of contents

- [System architecture](#system-architecture)
- [The image-fusion pipeline](#the-image-fusion-pipeline)
- [Repository layout](#repository-layout)
- [Network / port topology](#network--port-topology)
- [Hardware](#hardware)
- [Building](#building)
- [Running](#running)
- [Provisioning a Raspberry Pi](#provisioning-a-raspberry-pi)
- [Known issues & gotchas](#known-issues--gotchas)
- [Glossary](#glossary)
- [Credits & licensing](#credits--licensing)

---

## System architecture

Two physical devices cooperate over a local network. There are two deployment models in this
repo:

### 1. Streaming model (primary)

The Pi is a *thin* camera/display node; the laptop does all the heavy image processing. This
is the architecture the `LinuxFolder/` programs and the `RPI_Folder/*.sh` scripts implement.

```text
   Raspberry Pi (headset)                          Linux laptop (compute)
   ┌─────────────────────────┐                     ┌───────────────────────────────┐
   │ IMX219 IR camera  (cs0) │ ── H.264/RTP/UDP ─▶ │ udpsrc :5000  ─┐              │
   │ IMX219 visible    (cs1) │ ── H.264/RTP/UDP ─▶ │ udpsrc :5001  ─┤              │
   │                         │                     │     OpenCV fusion pipeline    │
   │ display (autovideosink) │ ◀─ H.264/RTP/UDP ── │  udpsink :5002/:5003 ◀─┘      │
   └─────────────────────────┘                     └───────────────────────────────┘
        raspivid + gst-launch                          GStreamer-backed cv::VideoCapture
```

- **Pi → laptop:** `raspivid` grabs each camera and pipes raw H.264 into `gst-launch`, which
  RTP-packetizes it and sends it over UDP (or TCP). See `RPI_Folder/*.sh`.
- **Laptop:** OpenCV's `VideoCapture(... CAP_GSTREAMER)` receives both streams, runs the
  fusion pipeline (below), and writes the result back out through a `VideoWriter` GStreamer
  pipeline.
- **Laptop → Pi:** the processed overlay is H.264/RTP/UDP-streamed back; the Pi decodes and
  displays it with `autovideosink`.

### 2. Edge model (alternative)

The Pi does the processing itself ("edge device") with no laptop in the loop. This is
`RPI_Folder/Mock CVG Program/singleCam.cpp`: it opens a `libcamerasrc` GStreamer pipeline
directly via OpenCV, runs the same fusion pipeline locally, and shows the result with
`cv::imshow`. Slower on Pi hardware, but self-contained.

---

## The image-fusion pipeline

Implemented in `LinuxFolder/Two Pipelines Image Processing/main.cpp` (streaming model) and
`RPI_Folder/Mock CVG Program/singleCam.cpp` (edge model). Both share the same stages:

| # | Stage | OpenCV call | Purpose |
|---|-------|-------------|---------|
| 1 | **Grayscale + crop/zoom** | `cvtColor`, ROI `Rect` | Reduce to the central region of interest. |
| 2 | **CLAHE equalization** | `createCLAHE(clipLimit=2.7)` | Local contrast enhancement on the IR frame. |
| 3 | **Yen auto-threshold** | `Yen(hist)` (`yen_threshold.cpp`) | Histogram-based threshold separating "hot"/bright regions from background. |
| 4 | **Top-k LUT remap** | `remap_lut_threshold(...)` | Stretches intensities above the threshold across the full 0–255 range. |
| 5 | **Color-map** | `applyColorMap(COLORMAP_JET)` | Turns the thresholded IR into a JET heat map; the threshold mask is packed into the alpha channel. |
| 6 | **Homography warp** | `warpPerspective(..., visibleToIRHomography)` | Re-projects the visible camera into the IR camera's viewpoint so the two align. |
| 7 | **Alpha blend** | `addWeighted(heatmap, 0.2, warpedVisible, 0.8)` | Produces the final fused overlay. |

The **homography matrices** (`homography_matrix.yaml`) are precomputed offline from a
checkerboard calibration; they encode the fixed geometric relationship between the two camera
lenses. `irToVisibleHomography` and `visibleToIRHomography` are inverses of each other.

**Yen thresholding** (Yen, Chang & Chang 1995) chooses a threshold that maximizes an entropy
criterion over the normalized histogram — fully automatic, no magic constant. See
`yen_threshold.cpp` for the reference implementation and citations.

---

## Repository layout

```text
Streaming_CVG/
├── README.md                         ← you are here
├── RPI_Folder/                       ← code & scripts that run ON the Raspberry Pi
│   ├── README.md
│   ├── *.sh                          ← raspivid + GStreamer streaming pipelines (UDP & TCP)
│   └── Mock CVG Program/             ← "edge" build: Pi does its own fusion (CMake + WiringPi)
│       ├── singleCam.cpp             ← main edge program
│       ├── yen_threshold.{cpp,h}     ← Yen auto-threshold
│       ├── CMakeLists.txt
│       └── Uncovered/                ← reference stills of each pipeline stage
└── LinuxFolder/                      ← code that runs ON the laptop (Makefile + OpenCV)
    ├── README.md
    ├── Single Pipeline/              ← one-stream receive→send-back proof of concept
    ├── Testing Dual GStreamerPipeline/  ← receive both streams, passthrough (no processing)
    └── Two Pipelines Image Processing/  ← full multithreaded fusion pipeline (canonical)
```

Each leaf directory has its own README (`RPI_Folder/README.md`, `LinuxFolder/README.md`) with
build/run specifics. Per-program details also live in the file-header comment block at the top
of each `main.cpp` / `singleCam.cpp`.

---

## Network / port topology

Ports differ between prototype iterations and **are not fully consistent across the scripts** —
treat the table below as the *intended* convention and always check the actual host/port in
the script or `main.cpp` you are running before wiring two machines together.

| Stream | Transport | Default port | Set in |
|--------|-----------|--------------|--------|
| Pi IR camera → laptop | UDP/RTP/H.264 | `5000` | `UDPDualPipeline.sh`, dual-pipeline `main.cpp` |
| Pi visible camera → laptop | UDP/RTP/H.264 | `5001` | `UDPDualPipeline.sh`, dual-pipeline `main.cpp` |
| Laptop fused IR → Pi | UDP/RTP/H.264 | `5002` | dual-pipeline `main.cpp` |
| Laptop fused visible/overlay → Pi | UDP/RTP/H.264 | `5003` | dual-pipeline `main.cpp` |
| Single-pipeline transmit (Pi → laptop) | UDP | `7001` | `UDPSinglePipelineTransmit.sh` |
| Single-pipeline receive (laptop → Pi) | UDP | `7002` | `UDPSinglePipelineRecieve.sh` |
| Single-pipeline TCP | TCP | `5001`/`5003` | `TCPSinglePipeline{Sender,Reciever}.sh` |

> ⚠️ The hardcoded IP addresses (`172.17.14x.x`) point at specific lab machines and the two
> headsets ("clinical" `172.17.140.192`, "streaming" `172.17.141.124`). **Replace every
> `host=`/`address=` value with the IPs of your own machines** before running.

---

## Hardware

- **Raspberry Pi Compute Module 4** on a **CM4-IO-BASE-B** carrier board.
- **Two IMX219 camera modules** — one NoIR/IR (`-cs 0`, GStreamer camera name
  `imx219@10`) and one visible (`-cs 1`). Captured at 640×480 @ 30 fps.
- **WiringPi** is linked by the edge build (`CMakeLists.txt`) for GPIO, though the current
  `singleCam.cpp` does not exercise it.
- Laptop: any Linux machine with a GPU/codec capable of H.264 decode/encode. The streaming
  `main.cpp` uses `openh264enc` (software); earlier variants reference `vaapih264enc` /
  `v4l2h264enc` (hardware).

---

## Building

### Laptop programs (`LinuxFolder/…`)

Requires **OpenCV 4 built with GStreamer support** and a working `pkg-config opencv4`.

```bash
cd "LinuxFolder/Two Pipelines Image Processing"
make            # → ./GStreamerTest_LINUX_LAPTOP_IMAGE_PROCESSED
make clean
```

The other two laptop folders build the same way (`make` produces `Single_Pipeline_Test` and
`Test_Dual_GStreamer_Pipelines` respectively).

> The `INC_PATH` in `Two Pipelines Image Processing/Makefile` contains an absolute path to a
> developer's home directory. Adjust it (or the `homography_matrix.yaml` path in `main.cpp`)
> for your machine.

### Pi edge program (`RPI_Folder/Mock CVG Program/`)

Requires OpenCV 4 (with GStreamer/libcamera) and WiringPi.

```bash
cd "RPI_Folder/Mock CVG Program"
cmake -S . -B build
cmake --build build      # → build/MockCVGProgram
```

---

## Running

### Streaming model

1. **On the laptop**, edit the `host=` IPs in the chosen `main.cpp`, `make`, and run the
   receiver/processor:
   ```bash
   ./GStreamerTest_LINUX_LAPTOP_IMAGE_PROCESSED
   ```
2. **On the Pi**, edit the laptop IP in the script and start the camera streams:
   ```bash
   ./UDPDualPipeline.sh         # both cameras out + processed video back
   ```
   The scripts `pkill raspivid gst-launch-1.0` first to free the cameras.

Press **ESC** in any OpenCV window to exit a laptop program.

### Edge model

```bash
./build/MockCVGProgram        # opens the IR camera locally, shows the fused overlay
```

---

## Provisioning a Raspberry Pi

The CM4 has no SD slot; flash its eMMC over USB.

1. Download the **Raspberry Pi OS (Buster, armhf)** image:
   <https://downloads.raspberrypi.com/raspios_armhf/images/raspios_armhf-2021-05-28/2021-05-07-raspios-buster-armhf.zip>
2. Flip the **CM4-IO-BASE-B boot switch to ON** (eMMC-boot/USB mass-storage mode).
3. Install **usbboot**: <https://github.com/raspberrypi/usbboot>. Power the Pi, connect it to
   your host via USB, run `usbboot` so the eMMC appears as a USB drive, then flash the image
   to it (e.g. with Raspberry Pi Imager / `dd`).
4. Flip the boot switch back to OFF and boot the Pi.

Buster is required for the `raspivid` + legacy-camera GStreamer path used by the streaming
scripts.

---

## Known issues & gotchas

- **Build artifacts are committed.** The CMake `build/` tree, `*.o` files, and compiled
  binaries are tracked in git. A `.gitignore` is now provided; the already-tracked artifacts
  should be removed with `git rm -r --cached` in a follow-up commit.
- **Hardcoded absolute paths** to `homography_matrix.yaml` and to a developer home directory
  exist in `main.cpp`/`Makefile`. Fix them for your environment.
- **Hardcoded IPs / ports** — see the topology table; the Pi receive ports in
  `UDPDualPipeline.sh` (5003/5004) do not line up with the laptop send ports in the
  dual-pipeline `main.cpp` (5002/5003). Reconcile them for your setup.
- `old.cpp` and `multithreadAttempt.cpp` are **archived scratch files**, not part of any
  build target.

---

## Glossary

| Term | Meaning |
|------|---------|
| **CVG** | Clinical Video Guidance — the on-headset display application. |
| **IR / NoIR** | Infrared camera (`-cs 0`); NoIR = Pi camera with the IR-cut filter removed. |
| **Homography** | 3×3 projective transform mapping one camera's image plane onto the other's. |
| **Yen threshold** | Automatic, entropy-maximizing histogram threshold. |
| **CLAHE** | Contrast-Limited Adaptive Histogram Equalization. |
| **RTP / `raspivid` / `gst-launch`** | Real-time transport protocol; Pi camera CLI; GStreamer pipeline launcher. |

---

## Credits & licensing

- Yen thresholding (`yen_threshold.cpp`) is adapted from
  [aivakov/OpenCV-hacks-C-](https://github.com/aivakov/OpenCV-hacks-C-/blob/master/Yen.cpp),
  **GNU GPL v3.0** — which makes the linked binaries GPL-v3 derivatives.
- The Single-Pipeline receiver is based on Simon D. Levy's *OpenCV_GStreamer* example
  (MIT License, 2019).
- Remaining code is UT Southwestern BMEN project work. Add an explicit project license if you
  intend to distribute.
