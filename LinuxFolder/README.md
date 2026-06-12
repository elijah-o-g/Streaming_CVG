# LinuxFolder — laptop (compute) side

Programs that run **on the Linux laptop**. They receive the Pi's camera streams over
GStreamer-backed OpenCV `VideoCapture`, optionally process them, and stream results back to
the headset via `VideoWriter`. See the [root README](../README.md) for the overall
architecture, the fusion-pipeline explanation, and the port topology.

The three folders are increasingly complete prototypes of the same idea:

| Folder | What it does | Status |
|--------|--------------|--------|
| `Single Pipeline/` | Receive **one** stream, display it, stream it back. | Proof of concept (Levy MIT example as base). |
| `Testing Dual GStreamerPipeline/` | Receive **both** streams, display, pass them back **unprocessed**. | Plumbing test — the processing block is an empty placeholder. |
| `Two Pipelines Image Processing/` | Receive both, run the **full fusion pipeline** on background threads, stream the overlay back. | **Canonical / most complete.** |

---

## Common build

Each folder has a `Makefile`. All require **OpenCV 4 built with GStreamer support**
(`pkg-config --libs opencv4` must resolve).

```bash
cd "Two Pipelines Image Processing"
make            # builds the executable named after the folder's purpose
make clean
```

Resulting binaries:

- `Single Pipeline/Single_Pipeline_Test`
- `Testing Dual GStreamerPipeline/Test_Dual_GStreamer_Pipelines`
- `Two Pipelines Image Processing/GStreamerTest_LINUX_LAPTOP_IMAGE_PROCESSED`

> ⚠️ `Two Pipelines Image Processing/Makefile` and `main.cpp` contain **absolute paths** into a
> developer's home directory (the `INC_PATH` and the `homography_matrix.yaml` load path).
> Edit them for your machine before building/running.

---

## `Two Pipelines Image Processing/` — the canonical program

| File | Purpose |
|------|---------|
| `main.cpp` | Multithreaded receive (one capture thread per camera) + fusion + stream-back. |
| `yen_thresholding.cpp` | Yen automatic histogram threshold (GPL-v3). |
| `yen_threshold.h` | Declares `int Yen(cv::Mat hist)`. |
| `homography_matrix.yaml` | Precomputed `irToVisible` / `visibleToIR` 3×3 homographies from checkerboard calibration. |
| `multithreadAttempt.cpp`, `old.cpp` | **Archived scratch — not built.** |

**Threading model:** `captureIRFrames` and `captureVisibleFrames` each run in their own
`std::thread`, continuously pulling the latest frame from their `VideoCapture` under a mutex.
The main loop reads the most recent frames, runs the fusion pipeline (see root README), and
writes the blended overlay back out through `visibleRPIWriter`.

**Run:**

```bash
# edit the host= IPs and the homography path in main.cpp first, then:
make
./GStreamerTest_LINUX_LAPTOP_IMAGE_PROCESSED      # ESC to quit
```

Start this **before** launching the Pi's `UDPDualPipeline.sh`, so the `udpsrc` receivers are
listening when the Pi begins transmitting.
