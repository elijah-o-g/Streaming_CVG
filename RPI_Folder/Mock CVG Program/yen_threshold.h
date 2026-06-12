/**
 * yen_threshold.h — declaration of the Yen automatic threshold.
 *
 * Yen's method (Yen, Chang & Chang 1995) picks a global grayscale threshold by
 * maximizing an entropy criterion over the image histogram — no tuning needed.
 * Used by the CVG fusion pipeline to separate "hot"/bright IR regions from
 * background. See yen_threshold.cpp for the implementation and citations.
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
