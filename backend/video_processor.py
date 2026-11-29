
import cv2
import os

def extract_frames(video_path, output_folder="processed_frames"):
    os.makedirs(output_folder, exist_ok=True)

    video = cv2.VideoCapture(video_path)

    if not video.isOpened():
        print("Error: Could not open video.")
        return []

    frames = []
    frame_count = 0

    while True:
        success, frame = video.read()

        if not success:
            break

        # Extract one frame every 30 frames
        if frame_count % 30 == 0:
            frame_path = os.path.join(
                output_folder,
                f"frame_{frame_count}.jpg"
            )

            cv2.imwrite(frame_path, frame)
            frames.append(frame_path)

        frame_count += 1

    video.release()

    print(f"Total frames processed: {len(frames)}")

    return frames
