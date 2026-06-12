/**
 * yen_threshold.h — declaration of the Yen automatic threshold.
 *
 * Duplicate of ../yen_threshold.h placed on the CMake include path
 * (see CMakeLists.txt target_include_directories). Keep the two in sync.
 *
 * Yen's method (Yen, Chang & Chang 1995) picks a global grayscale threshold by
 * maximizing an entropy criterion over the image histogram — no tuning needed.
 * See yen_threshold.cpp for the implementation and citations.
 *
 * Adapted from https://github.com/aivakov/OpenCV-hacks-C-/blob/master/Yen.cpp
 * Licensed under the GNU General Public License v3.0.
 */
#pragma once

#include "opencv2/imgproc/imgproc.hpp"
#include <limits>
#include <iostream>

/**
 * Yen — compute the Yen entropy-maximizing threshold from a histogram.
 *
 * @param data 256-element single-column histogram (CV_32F), as produced by
 *             cv::calcHist with 256 bins over the range [0, 256).
 * @return     Threshold in [0, 255], or -1 if none maximizes the criterion.
 */
int Yen(cv::Mat data);
