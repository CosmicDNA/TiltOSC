import json
import unittest
from unittest.mock import Mock

from rumble_feedback import RumbleFeedback


class RumbleFeedbackTests(unittest.TestCase):
    def test_sends_normalized_motor_values_to_connected_clients(self):
        feedback = RumbleFeedback()
        connection = Mock()
        feedback._connections.add(connection)

        feedback.on_vibration(None, None, 128, 255, 0, None)

        connection.send.assert_called_once_with(
            json.dumps({
                "large_motor": 128 / 255.0,
                "small_motor": 1.0,
                "intensity": 75,
            })
        )

    def test_stop_message_is_sent_over_the_persistent_connection(self):
        feedback = RumbleFeedback()
        connection = Mock()
        feedback._connections.add(connection)

        feedback.on_vibration(None, None, 255, 255, 0, None)
        feedback.on_vibration(None, None, 0, 0, 0, None)

        self.assertEqual(
            [call.args[0] for call in connection.send.call_args_list],
            [
                json.dumps({"large_motor": 1.0, "small_motor": 1.0, "intensity": 100}),
                json.dumps({"large_motor": 0.0, "small_motor": 0.0, "intensity": 0}),
            ],
        )

    def test_motor_values_are_clamped_to_byte_range(self):
        feedback = RumbleFeedback()
        connection = Mock()
        feedback._connections.add(connection)

        feedback.on_vibration(None, None, 300, -10, 0, None)

        connection.send.assert_called_once_with(
            json.dumps({"large_motor": 1.0, "small_motor": 0.0, "intensity": 50})
        )

    def test_intensity_is_average_motor_percent(self):
        feedback = RumbleFeedback()
        connection = Mock()
        feedback._connections.add(connection)

        feedback.on_vibration(None, None, 128, 0, 0, None)

        connection.send.assert_called_once_with(
            json.dumps({
                "large_motor": 128 / 255.0,
                "small_motor": 0.0,
                "intensity": 25,
            })
        )

    def test_mixed_motor_average_is_normalized(self):
        feedback = RumbleFeedback()
        connection = Mock()
        feedback._connections.add(connection)

        feedback.on_vibration(None, None, 200, 100, 0, None)

        connection.send.assert_called_once_with(
            json.dumps({
                "large_motor": 200 / 255.0,
                "small_motor": 100 / 255.0,
                "intensity": 59,
            })
        )


if __name__ == "__main__":
    unittest.main()
