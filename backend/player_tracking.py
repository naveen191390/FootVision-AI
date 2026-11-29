
from ultralytics import YOLO
import os

model = YOLO("yolov8n.pt")


def track_players(video_path):

    if not os.path.exists(video_path):
        print("Video not found!")
        return

    print("Starting football player tracking...")

    unique_ids = set()
    total_frames = 0

    results = model.track(
        source=video_path,
        tracker="bytetrack.yaml",
        classes=[0],
        persist=True,
        stream=True,
        save=True,
        project="tracking_results",
        name="football_tracking",
        exist_ok=True,
        verbose=False
    )

    for result in results:
        total_frames += 1

        if result.boxes is not None and result.boxes.id is not None:
            tracking_ids = result.boxes.id.int().cpu().tolist()
            unique_ids.update(tracking_ids)

        print(f"Processed frame: {total_frames}", end="\r")

    print("\nTracking completed!")
    print("Total frames processed:", total_frames)
    print("Unique tracking IDs:", len(unique_ids))
    print("Tracked video saved in:")
    print("tracking_results/football_tracking")


if __name__ == "__main__":

    upload_folder = "uploads"

    videos = [
        os.path.join(upload_folder, file)
        for file in os.listdir(upload_folder)
        if file.lower().endswith((".mp4", ".mov", ".avi", ".mkv"))
    ]

    if videos:
        track_players(videos[0])
    else:
        print("No uploaded videos found!")
