
import cv2
import numpy as np


class PlayerReID:

    def __init__(self, similarity_threshold=0.90):
        self.similarity_threshold = similarity_threshold

        self.player_features = {}
        self.next_player_id = 1

        # Store last known bounding box for each player
        self.player_positions = {}

        # Number of frames since last detection
        self.player_last_seen = {}

        # Maximum frames to retain a missing player
        self.max_missing_frames = 90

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

    def match_player(
        self,
        feature,
        used_player_ids=None,
        current_position=None
    ):

        if feature is None:
            return None

        if used_player_ids is None:
            used_player_ids = set()

        best_id = None
        best_score = -1

        for player_id, old_feature in self.player_features.items():

            if player_id in used_player_ids:
                continue

            missing_frames = self.player_last_seen.get(
                player_id,
                0
            )

            if missing_frames > self.max_missing_frames:
                continue

            score = cv2.compareHist(
                feature,
                old_feature.astype("float32"),
                cv2.HISTCMP_CORREL
            )

            # Appearance score
            if score > best_score:
                best_score = score
                best_id = player_id

        if (
            best_id is not None
            and best_score >= self.similarity_threshold
        ):

            old_feature = self.player_features[best_id]

            updated_feature = (
                0.8 * old_feature + 0.2 * feature
            )

            self.player_features[best_id] = updated_feature

            return best_id

        return None

    def update_player(self, player_id, feature, position=None):

        if feature is not None:

            if player_id in self.player_features:

                old_feature = self.player_features[player_id]

                self.player_features[player_id] = (
                    0.8 * old_feature + 0.2 * feature
                )

            else:

                self.player_features[player_id] = feature

        if position is not None:
            self.player_positions[player_id] = position

        self.player_last_seen[player_id] = 0

    def create_player(self, feature, position=None):

        player_id = self.next_player_id

        self.next_player_id += 1

        if feature is not None:
            self.player_features[player_id] = feature

        if position is not None:
            self.player_positions[player_id] = position

        self.player_last_seen[player_id] = 0

        return player_id

    def update_missing_players(self, visible_player_ids):

        for player_id in list(self.player_last_seen.keys()):

            if player_id not in visible_player_ids:

                self.player_last_seen[player_id] += 1
