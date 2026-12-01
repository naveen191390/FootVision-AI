
import cv2
import numpy as np


class PlayerReID:

    def __init__(self, similarity_threshold=0.85):
        self.similarity_threshold = similarity_threshold
        self.player_features = {}
        self.next_player_id = 1

    def extract_feature(self, frame, box):
        x1, y1, x2, y2 = map(int, box)

        height, width = frame.shape[:2]

        x1 = max(0, min(x1, width - 1))
        y1 = max(0, min(y1, height - 1))
        x2 = max(x1 + 1, min(x2, width))
        y2 = max(y1 + 1, min(y2, height))

        crop = frame[y1:y2, x1:x2]

        if crop.size == 0:
            return None

        crop = cv2.resize(crop, (64, 128))
        hsv = cv2.cvtColor(crop, cv2.COLOR_BGR2HSV)

        histogram = cv2.calcHist(
            [hsv],
            [0, 1],
            None,
            [16, 16],
            [0, 180, 0, 256]
        )

        cv2.normalize(histogram, histogram)

        return histogram.flatten().astype("float32")

    def match_player(self, feature, used_player_ids=None):

        if feature is None:
            return None

        if used_player_ids is None:
            used_player_ids = set()

        best_id = None
        best_score = -1

        for player_id, old_feature in self.player_features.items():

            if player_id in used_player_ids:
                continue

            score = cv2.compareHist(
                feature,
                old_feature.astype("float32"),
                cv2.HISTCMP_CORREL
            )

            if score > best_score:
                best_score = score
                best_id = player_id

        if best_id is not None and best_score >= self.similarity_threshold:

            self.player_features[best_id] = (
                0.8 * self.player_features[best_id]
                + 0.2 * feature
            )

            return best_id

        new_id = self.next_player_id
        self.next_player_id += 1

        self.player_features[new_id] = feature

        return new_id
