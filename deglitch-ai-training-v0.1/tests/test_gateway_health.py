import hashlib
import hmac
import unittest

from api.gateway_health import _canonical_message, _verify_signature
from fastapi import HTTPException


class GatewayHealthSignatureTests(unittest.TestCase):
    def test_valid_signature_is_accepted(self):
        secret = "a" * 64
        timestamp = "1763683200"
        nonce = "abcdefghijklmnopQRSTUVWX"
        gateway_id = "deglitch-sg-gateway-01"
        body = b'{"schema_version":1}'
        message = _canonical_message(timestamp, nonce, gateway_id, body)
        signature = hmac.new(secret.encode(), message, hashlib.sha256).hexdigest()

        _verify_signature(
            gateway_id=gateway_id,
            timestamp=timestamp,
            nonce=nonce,
            signature=signature,
            body=body,
            secret=secret,
            now_epoch=1763683200,
        )

    def test_invalid_signature_is_rejected(self):
        with self.assertRaises(HTTPException) as raised:
            _verify_signature(
                gateway_id="deglitch-sg-gateway-01",
                timestamp="1763683200",
                nonce="abcdefghijklmnopQRSTUVWX",
                signature="0" * 64,
                body=b"{}",
                secret="a" * 64,
                now_epoch=1763683200,
            )
        self.assertEqual(raised.exception.status_code, 401)

    def test_stale_timestamp_is_rejected(self):
        with self.assertRaises(HTTPException) as raised:
            _verify_signature(
                gateway_id="deglitch-sg-gateway-01",
                timestamp="1763680000",
                nonce="abcdefghijklmnopQRSTUVWX",
                signature="0" * 64,
                body=b"{}",
                secret="a" * 64,
                now_epoch=1763683200,
            )
        self.assertEqual(raised.exception.status_code, 401)


if __name__ == "__main__":
    unittest.main()
