
from ultralytics import YOLO
import cv2
import os

# Load pretrained YOLO model
model = YOLO("yolov8n.pt")


def detect_players(input_folder="processed_frames",
                   output_folder="detected_players"):

    os.makedirs(output_folder, exist_ok=True)

    if not os.path.exists(input_folder):
        print("Frame folder not found!")
        return

    frame_files = [
        file for file in os.listdir(input_folder)
        if file.lower().endswith((".jpg", ".jpeg", ".png"))
    ]

    if not frame_files:
        print("No frames found!")
        return

    total_players = 0

    for filename in sorted(frame_files):

        image_path = os.path.join(input_folder, filename)

        image = cv2.imread(image_path)

        if image is None:
            continue

        # Detect people (class 0)
        results = model(image, classes=[0], verbose=False)

        for result in results:
            total_players += len(result.boxes)

            annotated_image = result.plot()

            output_path = os.path.join(
                output_folder,
                filename
            )

            cv2.imwrite(output_path, annotated_image)

    print("Player detection completed!")
    print("Total person detections:", total_players)
    print("Results saved in:", output_folder)


if __name__ == "__main__":
    detect_players()
