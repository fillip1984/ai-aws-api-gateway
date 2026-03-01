import base64
import json


def _json_response(status_code, body):
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(body),
    }


def _parse_json_body(event):
    raw_body = event.get("body") or "{}"

    if event.get("isBase64Encoded"):
        raw_body = base64.b64decode(raw_body).decode("utf-8")

    return json.loads(raw_body)


def lambda_handler(event, context):
    http_context = event.get("requestContext", {}).get("http", {})
    method = (http_context.get("method") or "").upper()
    path = http_context.get("path") or ""

    if method == "GET" and path == "/hello":
        return _json_response(200, {"message": "Hello, world from Lambda!"})

    if method == "POST" and path == "/policy-updates":
        try:
            payload = _parse_json_body(event)
        except (json.JSONDecodeError, ValueError):
            return _json_response(400, {"message": "Invalid JSON payload."})

        policy_update = {
            "vehicle": {
                "make": payload.get("vehicle", {}).get("make"),
                "model": payload.get("vehicle", {}).get("model"),
                "year": payload.get("vehicle", {}).get("year"),
                "vin": payload.get("vehicle", {}).get("vin"),
            },
            "driver": {
                "first": payload.get("driver", {}).get("first"),
                "last": payload.get("driver", {}).get("last"),
                "gender": payload.get("driver", {}).get("gender"),
                "address": payload.get("driver", {}).get("address"),
            },
        }

        print("Policy update received:", json.dumps(policy_update))

        return _json_response(
            202,
            {
                "message": "Policy update accepted and logged.",
                "received": policy_update,
            },
        )

    return _json_response(
        404,
        {
            "message": "Route not found.",
            "supported_routes": ["GET /hello", "POST /policy-updates"],
        },
    )
