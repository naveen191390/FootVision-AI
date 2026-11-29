
import cv2
import os
import csv
from ultralytics import YOLO


def analyze_performance(video_path):

    model = YOLO("yolov8n.pt")

    player_stats = {}
    total_frames = 0

    results = model.track(
        source=video_path,
        tracker="bytetrack.yaml",
        classes=[0],
        persist=True,
        stream=True,
        verbose=False
    )

    for result in results:

        total_frames += 1

        if result.boxes is None or result.boxes.id is None:
            continue

        boxes = result.boxes.xywh.cpu().numpy()
        ids = result.boxes.id.cpu().numpy().astype(int)

        for box, player_id in zip(boxes, ids):

            center_x = float(box[0])
            center_y = float(box[1])

            if player_id not in player_stats:
                player_stats[player_id] = {
                    "frames_detected": 0,
                    "total_movement_pixels": 0,
                    "last_position": None
                }

            stats = player_stats[player_id]
            stats["frames_detected"] += 1

            previous = stats["last_position"]

            if previous is not None:
                distance = (
                    (center_x - previous[0]) ** 2
                    + (center_y - previous[1]) ** 2
                ) ** 0.5

                stats["total_movement_pixels"] += distance

            stats["last_position"] = (center_x, center_y)

    results_list = []

    for player_id, stats in player_stats.items():

        results_list.append({
            "player_id": int(player_id),
            "frames_detected": int(stats["frames_detected"]),
            "total_movement_pixels": round(
                float(stats["total_movement_pixels"]), 2
            )
        })

    output_folder = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        "performance_results"
    )

    os.makedirs(output_folder, exist_ok=True)

    output_file = os.path.join(
        output_folder,
        "player_performance.csv"
    )

    with open(output_file, "w", newline="", encoding="utf-8") as csvfile:

        writer = csv.DictWriter(
            csvfile,
            fieldnames=[
                "player_id",
                "frames_detected",
                "total_movement_pixels"
            ]
        )

        writer.writeheader()
        writer.writerows(results_list)

    print("Performance analysis completed!")
    print("CSV saved at:", output_file)

    return {
        "total_frames": total_frames,
        "total_players": len(results_list),
        "players": results_list
    }
