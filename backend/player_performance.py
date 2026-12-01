
import cv2
import os
import csv

from ultralytics import YOLO
from player_reid import PlayerReID
from camera_shot_detector import detect_camera_shots, classify_shot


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

    mask = cv2.inRange(
        hsv,
        (25, 35, 30),
        (100, 255, 255)
    )

    green_ratio = cv2.countNonZero(mask) / mask.size

    return green_ratio >= 0.20


# ==========================================
# SHOT LOOKUP
# ==========================================

def get_current_shot(frame_number, shot_results):

    current_shot = None

    for index, shot in enumerate(shot_results):

        if shot["start_frame"] <= frame_number:
            current_shot = shot
        else:
            break

    return current_shot


# ==========================================
# PLAYER PERFORMANCE ANALYSIS
# ==========================================

def analyze_performance(video_path):

    if not os.path.exists(video_path):
        raise FileNotFoundError(video_path)

    print("\nDetecting camera shots...")

    shot_results = detect_camera_shots(video_path)

    if not shot_results:
        shot_results = [{
            "start_frame": 0,
            "shot_type": "OTHER"
        }]

    print("\nLoading YOLO model...")

    model = YOLO("yolov8n.pt")

    reid = PlayerReID(similarity_threshold=0.90)

    player_stats = {}
    track_to_player = {}

    total_frames = 0
    filtered_detections = 0
    max_players_in_frame = 0

    current_shot_start = -1
    current_shot_type = "OTHER"

    output_folder = os.path.join(
        os.path.dirname(os.path.abspath(__file__)),
        "performance_results"
    )

    os.makedirs(output_folder, exist_ok=True)

    output_video = os.path.join(
        output_folder,
        "player_tracking_output.mp4"
    )

    video_writer = None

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

            shot = get_current_shot(
                total_frames - 1,
                shot_results
            )

            if shot is None:
                shot_type = "OTHER"
                shot_start = 0
            else:
                shot_type = shot["shot_type"]
                shot_start = shot["start_frame"]

            # Detect a new camera shot
            if shot_start != current_shot_start:

                current_shot_start = shot_start
                current_shot_type = shot_type

                # Clear ByteTrack mapping after camera cut.
                # ReID can attempt to reconnect identities.
                track_to_player.clear()

                print(
                    f"New shot at frame {total_frames - 1}: "
                    f"{current_shot_type}"
                )

            if video_writer is None:

                height, width = frame.shape[:2]

                video_writer = cv2.VideoWriter(
                    output_video,
                    cv2.VideoWriter_fourcc(*"mp4v"),
                    30,
                    (width, height)
                )

                if not video_writer.isOpened():
                    raise RuntimeError(
                        "Could not create output video"
                    )

            used_player_ids = set()

            if (
                result.boxes is None
                or result.boxes.id is None
            ):

                reid.update_missing_players(
                    used_player_ids
                )

                cv2.putText(
                    frame,
                    current_shot_type,
                    (20, 40),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    1,
                    (0, 255, 255),
                    2
                )

                video_writer.write(frame)
                continue

            boxes = result.boxes.xyxy.cpu().numpy()

            track_ids = (
                result.boxes.id.cpu()
                .numpy()
                .astype(int)
            )

            for box, track_id in zip(boxes, track_ids):

                x1, y1, x2, y2 = map(int, box)

                # Wide-angle shots require pitch filtering.
                if current_shot_type == "WIDE_ANGLE":

                    if not is_on_pitch(frame, box):
                        filtered_detections += 1
                        continue

                # Close-ups are retained without pitch filtering.
                # These are visible-person detections, not
                # confirmed football-player identities.

                feature = reid.extract_feature(
                    frame,
                    box
                )

                center_x = float((x1 + x2) / 2)
                center_y = float((y1 + y2) / 2)

                position = (center_x, center_y)

                if track_id in track_to_player:

                    player_id = track_to_player[track_id]

                else:

                    player_id = reid.match_player(
                        feature,
                        used_player_ids,
                        position
                    )

                    if player_id is None:

                        player_id = reid.create_player(
                            feature,
                            position
                        )

                    track_to_player[track_id] = player_id

                if player_id in used_player_ids:
                    continue

                used_player_ids.add(player_id)

                reid.update_player(
                    player_id,
                    feature,
                    position
                )

                if player_id not in player_stats:

                    player_stats[player_id] = {
                        "frames_detected": 0,
                        "total_movement_pixels": 0,
                        "last_position": None,
                        "wide_angle_frames": 0,
                        "close_up_frames": 0
                    }

                stats = player_stats[player_id]

                stats["frames_detected"] += 1

                if current_shot_type == "WIDE_ANGLE":
                    stats["wide_angle_frames"] += 1

                elif current_shot_type == "CLOSE_UP":
                    stats["close_up_frames"] += 1

                previous = stats["last_position"]

                # Only calculate movement during wide-angle shots.
                # Camera changes make close-up pixel movement
                # incomparable with pitch movement.
                if (
                    previous is not None
                    and current_shot_type == "WIDE_ANGLE"
                ):

                    distance = (
                        (center_x - previous[0]) ** 2
                        + (center_y - previous[1]) ** 2
                    ) ** 0.5

                    stats["total_movement_pixels"] += distance

                if current_shot_type == "WIDE_ANGLE":
                    stats["last_position"] = position

                color = (
                    (0, 255, 0)
                    if current_shot_type == "WIDE_ANGLE"
                    else (0, 165, 255)
                )

                cv2.rectangle(
                    frame,
                    (x1, y1),
                    (x2, y2),
                    color,
                    2
                )

                label = (
                    f"Player {player_id}"
                    if current_shot_type == "WIDE_ANGLE"
                    else f"Person {player_id}"
                )

                cv2.putText(
                    frame,
                    label,
                    (x1, max(y1 - 10, 20)),
                    cv2.FONT_HERSHEY_SIMPLEX,
                    0.6,
                    color,
                    2
                )

            if current_shot_type == "WIDE_ANGLE":

                max_players_in_frame = max(
                    max_players_in_frame,
                    len(used_player_ids)
                )

            reid.update_missing_players(
                used_player_ids
            )

            cv2.putText(
                frame,
                current_shot_type,
                (20, 40),
                cv2.FONT_HERSHEY_SIMPLEX,
                1,
                (0, 255, 255),
                2
            )

            video_writer.write(frame)

    finally:

        if video_writer is not None:
            video_writer.release()

    # ======================================
    # PREPARE RESULTS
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
            ),

            "wide_angle_frames": int(
                stats["wide_angle_frames"]
            ),

            "close_up_frames": int(
                stats["close_up_frames"]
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

        fieldnames = [
            "player_id",
            "frames_detected",
            "total_movement_pixels",
            "wide_angle_frames",
            "close_up_frames"
        ]

        writer = csv.DictWriter(
            csvfile,
            fieldnames=fieldnames
        )

        writer.writeheader()
        writer.writerows(results_list)

    # ======================================
    # FINAL SUMMARY
    # ======================================

    print("\n========== FOOTVISION AI ==========")

    print("Analysis completed!")
    print("Total frames:", total_frames)

    print("Candidate person IDs:", len(results_list))

    print(
        "Maximum simultaneous pitch IDs:",
        max_players_in_frame
    )

    print("Filtered detections:", filtered_detections)

    print("Detected shots:", len(shot_results))

    print("CSV saved at:", output_file)
    print("Annotated video saved at:", output_video)

    print("===================================")

    return {

        "total_frames": total_frames,

        "total_players": len(results_list),

        "max_players_in_frame": max_players_in_frame,

        "players": results_list

    }
