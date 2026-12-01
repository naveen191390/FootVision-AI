
import cv2
import os
import csv

from ultralytics import YOLO
from player_reid import PlayerReID


# ==========================================
# FOOTBALL PITCH FILTERING
# ==========================================

def is_on_pitch(frame, box):

    height, width = frame.shape[:2]

    x1, y1, x2, y2 = map(int, box)

    center_x = (x1 + x2) // 2
    foot_y = y2

    patch_width = max(10, (x2 - x1) // 3)
    patch_height = max(10, (y2 - y1) // 10)

    left = max(0, center_x - patch_width)
    right = min(width, center_x + patch_width)

    top = max(0, foot_y - patch_height)
    bottom = min(height, foot_y)

    if right <= left or bottom <= top:
        return False

    patch = frame[top:bottom, left:right]

    if patch.size == 0:
        return False

    hsv = cv2.cvtColor(patch, cv2.COLOR_BGR2HSV)

    lower_green = (25, 35, 30)
    upper_green = (100, 255, 255)

    mask = cv2.inRange(
        hsv,
        lower_green,
        upper_green
    )

    green_ratio = cv2.countNonZero(mask) / mask.size

    return green_ratio >= 0.20


# ==========================================
# PLAYER PERFORMANCE ANALYSIS
# ==========================================

def analyze_performance(video_path):

    model = YOLO("yolov8n.pt")

    reid = PlayerReID(
        similarity_threshold=0.90
    )

    player_stats = {}
    track_to_player = {}

    total_frames = 0
    filtered_detections = 0

    # Maximum simultaneous player IDs
    max_players_in_frame = 0

    # Output folder
    output_folder = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        "performance_results"
    )

    os.makedirs(output_folder, exist_ok=True)

    # Output video
    output_video = os.path.join(
        output_folder,
        "player_tracking_output.mp4"
    )

    video_writer = None

    # YOLO tracking
    results = model.track(
        source=video_path,
        tracker="bytetrack.yaml",
        classes=[0],
        persist=True,
        stream=True,
        verbose=False
    )

    try:

        for result in results:

            total_frames += 1

            frame = result.orig_img.copy()

            # Initialize video writer
            if video_writer is None:

                height, width = frame.shape[:2]

                fourcc = cv2.VideoWriter_fourcc(*"mp4v")

                video_writer = cv2.VideoWriter(
                    output_video,
                    fourcc,
                    30,
                    (width, height)
                )

                if not video_writer.isOpened():
                    raise RuntimeError(
                        "Could not create output video"
                    )

            used_player_ids = set()

            # No detections
            if (
                result.boxes is None
                or result.boxes.id is None
            ):

                reid.update_missing_players(
                    used_player_ids
                )

                video_writer.write(frame)
                continue

            boxes = result.boxes.xyxy.cpu().numpy()

            track_ids = (
                result.boxes.id.cpu()
                .numpy()
                .astype(int)
            )

            # Process detections
            for box, track_id in zip(boxes, track_ids):

                # Pitch filtering
                if not is_on_pitch(frame, box):

                    filtered_detections += 1
                    continue

                # Extract appearance feature
                feature = reid.extract_feature(
                    frame,
                    box
                )

                # Bounding box
                x1, y1, x2, y2 = map(int, box)

                # Player centre
                center_x = float((x1 + x2) / 2)
                center_y = float((y1 + y2) / 2)

                position = (center_x, center_y)

                # Existing tracking ID
                if track_id in track_to_player:

                    player_id = track_to_player[track_id]

                else:

                    # Try matching an existing player
                    player_id = reid.match_player(
                        feature,
                        used_player_ids,
                        position
                    )

                    # Create new identity if no match
                    if player_id is None:

                        player_id = reid.create_player(
                            feature,
                            position
                        )

                    track_to_player[track_id] = player_id

                # Prevent duplicate IDs in the same frame
                if player_id in used_player_ids:
                    continue

                used_player_ids.add(player_id)

                # Update ReID information
                reid.update_player(
                    player_id,
                    feature,
                    position
                )

                # Initialize player statistics
                if player_id not in player_stats:

                    player_stats[player_id] = {
                        "frames_detected": 0,
                        "total_movement_pixels": 0,
                        "last_position": None
                    }

                stats = player_stats[player_id]

                stats["frames_detected"] += 1

                # Calculate movement
                previous = stats["last_position"]

                if previous is not None:

                    distance = (
                        (center_x - previous[0]) ** 2
                        + (center_y - previous[1]) ** 2
                    ) ** 0.5

                    stats["total_movement_pixels"] += distance

                stats["last_position"] = position

                # Draw bounding box
                cv2.rectangle(
                    frame,
                    (x1, y1),
                    (x2, y2),
                    (0, 255, 0),
                    2
                )

                # Draw player ID
                cv2.putText(
                    frame,
                    f"Player {player_id}",
                    (x1, max(y1 - 10, 20)),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.6,
                    (0, 255, 0),
                    2
                )

            # Update maximum simultaneous players
            max_players_in_frame = max(
                max_players_in_frame,
                len(used_player_ids)
            )

            # Update missing-player counters
            reid.update_missing_players(
                used_player_ids
            )

            # Save annotated frame
            video_writer.write(frame)

    finally:

        if video_writer is not None:
            video_writer.release()

    # ======================================
    # PREPARE PLAYER RESULTS
    # ======================================

    results_list = []

    for player_id, stats in player_stats.items():

        results_list.append({

            "player_id": int(player_id),

            "frames_detected": int(
                stats["frames_detected"]
            ),

            "total_movement_pixels": round(
                float(stats["total_movement_pixels"]),
                2
            )

        })

    # ======================================
    # SAVE CSV
    # ======================================

    output_file = os.path.join(
        output_folder,
        "player_performance.csv"
    )

    with open(
        output_file,
        "w",
        newline="",
        encoding="utf-8"
    ) as csvfile:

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

    # ======================================
    # FINAL SUMMARY
    # ======================================

    print("\n========== FOOTVISION AI ==========")

    print("Analysis completed!")

    print("Total frames:", total_frames)

    print(
        "Unique candidate player IDs:",
        len(results_list)
    )

    print(
        "Maximum simultaneous player IDs:",
        max_players_in_frame
    )

    print(
        "Filtered detections:",
        filtered_detections
    )

    print("CSV saved at:", output_file)

    print("Annotated video saved at:", output_video)

    print("===================================")

    return {

        "total_frames": total_frames,

        "total_players": len(results_list),

        "max_players_in_frame": max_players_in_frame,

        "players": results_list

    }
