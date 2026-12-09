import secrets
import unittest
from datetime import timedelta
from unittest.mock import patch

from starlette.datastructures import Secret
from src.util import jwt as jwt_util


class JWTTests(unittest.TestCase):

    def setUp(self):
        self.dev_secret = Secret(secrets.token_hex(32))
        self.prod_secret = Secret(secrets.token_hex(32))
        self.payload = {
            "sub": "test@example.com",
            "role": "admin",
        }

    def test_valid_token(self):
        token = jwt_util.create_access_token(self.payload)
        decoded = jwt_util.decode_access_token(token)

        self.assertIsNotNone(decoded)
        self.assertEqual(decoded["sub"], self.payload["sub"])
        self.assertEqual(decoded["role"], "admin")

    def test_expired_token(self):
        token = jwt_util.create_access_token(
            self.payload,
            expires_delta=timedelta(seconds=-60),
        )

        self.assertIsNone(jwt_util.decode_access_token(token))

    def test_invalid_token(self):
        self.assertIsNone(
            jwt_util.decode_access_token("invalid-token")
        )

    def test_dev_token_rejected_by_prod(self):
        with patch.object(jwt_util, "SECRET_KEY", self.dev_secret):
            token = jwt_util.create_access_token(self.payload)

        with patch.object(jwt_util, "SECRET_KEY", self.prod_secret):
            self.assertIsNone(jwt_util.decode_access_token(token))

    def test_prod_token_rejected_by_dev(self):
        with patch.object(jwt_util, "SECRET_KEY", self.prod_secret):
            token = jwt_util.create_access_token(self.payload)

        with patch.object(jwt_util, "SECRET_KEY", self.dev_secret):
            self.assertIsNone(jwt_util.decode_access_token(token))


if __name__ == "__main__":
    unittest.main()
