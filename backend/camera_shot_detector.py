
import cv2
import os


def classify_shot(frame):
    height, width = frame.shape[:2]

    hsv = cv2.cvtColor(frame, cv2.COLOR_BGR2HSV)

    green_mask = cv2.inRange(
        hsv,
        (25, 35, 30),
        (100, 255, 255)
    )

    green_ratio = cv2.countNonZero(green_mask) / (height * width)
    print(f"Green percentage: {green_ratio * 100:.2f}%")

    if green_ratio >= 0.50:
        return "WIDE_ANGLE"

    else:
        return "CLOSE_UP"


def detect_camera_shots(video_path, threshold=0.25):

    if not os.path.exists(video_path):
        print("Video file not found:", video_path)
        return []

    cap = cv2.VideoCapture(video_path)

    if not cap.isOpened():
        print("Could not open video.")
        return []

    previous_histogram = None
    frame_number = 0
    shot_changes = [0]

    while True:
        success, frame = cap.read()

        if not success:
            break

        hsv = cv2.cvtColor(frame, cv2.COLOR_BGR2HSV)

        histogram = cv2.calcHist(
            [hsv],
            [0, 1],
            None,
            [32, 32],
            [0, 180, 0, 256]
        )

        cv2.normalize(histogram, histogram)

        if previous_histogram is not None:

            difference = cv2.compareHist(
                previous_histogram,
                histogram,
                cv2.HISTCMP_BHATTACHARYYA
            )

            if difference > threshold:
                shot_changes.append(frame_number)

                print(
                    f"Camera cut at frame {frame_number}"
                )

        previous_histogram = histogram
        frame_number += 1

    cap.release()

    # Classify each detected shot using its first frame
    cap = cv2.VideoCapture(video_path)

    shot_results = []

    for start_frame in shot_changes:

        cap.set(cv2.CAP_PROP_POS_FRAMES, start_frame)
        success, frame = cap.read()

        if not success:
            continue

        shot_type = classify_shot(frame)

        shot_results.append({
            "start_frame": start_frame,
            "shot_type": shot_type
        })

    cap.release()

    print("\nSHOT CLASSIFICATION RESULTS")

    for shot in shot_results:
        print(
            f"Frame {shot['start_frame']}: "
            f"{shot['shot_type']}"
        )

    print("\nTotal frames:", frame_number)
    print("Total detected shots:", len(shot_results))

    return shot_results


if __name__ == "__main__":

    video_path = input("Enter video path: ").strip().strip('"')

    detect_camera_shots(video_path)
