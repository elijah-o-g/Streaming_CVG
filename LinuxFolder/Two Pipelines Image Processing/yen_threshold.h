/**
 * yen_threshold.h — declaration of the Yen automatic threshold (laptop build).
 *
 * Implemented in yen_thresholding.cpp. Yen's method picks a global grayscale
 * threshold by maximizing an entropy criterion over the image histogram; the
 * CVG fusion pipeline uses it to isolate bright/"hot" IR regions.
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
 * @param data 256-element single-column histogram (CV_32F) from cv::calcHist.
 * @return     Threshold in [0, 255], or -1 if none maximizes the criterion.
 */
int Yen(cv::Mat data);
