
import os
from video_processor import extract_frames

upload_folder = "uploads"

videos = [
    os.path.join(upload_folder, file)
    for file in os.listdir(upload_folder)
    if file.lower().endswith((".mp4", ".mov", ".avi", ".mkv"))
]

if not videos:
    print("No uploaded videos found!")
else:
    video_path = videos[0]

    print("Processing video:", video_path)

    frames = extract_frames(video_path)

    print("Frame extraction completed!")
    print("Extracted frames:", len(frames))
