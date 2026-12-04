
import cv2
from ultralytics import YOLO
from collections import Counter

model = YOLO("yolov8m.pt")

video = cv2.VideoCapture("videos/argentina_france_final.mp4")

fps = video.get(cv2.CAP_PROP_FPS)
width = int(video.get(cv2.CAP_PROP_FRAME_WIDTH))
height = int(video.get(cv2.CAP_PROP_FRAME_HEIGHT))

output = cv2.VideoWriter(
    "tracking_test.mp4",
    cv2.VideoWriter_fourcc(*"mp4v"),
    fps,
    (width, height)
)

video.set(cv2.CAP_PROP_POS_FRAMES, 500)

frame_count = 0
unique_ids = set()

while frame_count < 300:

    success, frame = video.read()

    if not success:
        break

    results = model.track(
    frame,
    persist=True,
    tracker="bytetrack_custom.yaml",
    classes=[0],
    conf=0.25,
    imgsz=960,
    verbose=False
    )[0]

    if results.boxes.id is not None:
        ids = results.boxes.id.int().cpu().tolist()
        unique_ids.update(ids)

        if frame_count % 30 == 0:
            print(
                "Frame:", frame_count,
                "Visible people:", len(ids),
                "Track IDs:", ids
            )

    annotated = results.plot()
    output.write(annotated)

    frame_count += 1

video.release()
output.release()

print("\nTracking test completed")
print("Frames processed:", frame_count)
print("Unique tracking IDs:", len(unique_ids))
print("Saved: tracking_test.mp4")
