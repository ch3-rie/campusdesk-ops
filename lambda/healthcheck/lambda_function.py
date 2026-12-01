import json, os, time, urllib.request
import boto3

URL = os.environ["HEALTH_URL"]
cw = boto3.client("cloudwatch")

def lambda_handler(event, context):
    t0, ok, status, err = time.time(), 0, None, None
    try:
        with urllib.request.urlopen(URL, timeout=10) as r:
            status = r.status
            ok = 1 if status == 200 and "OK" in r.read(100).decode() else 0
    except Exception as e:
        err = str(e)
    ms = round((time.time() - t0) * 1000)
    cw.put_metric_data(Namespace="CampusDesk", MetricData=[
        {"MetricName": "HealthCheckOK", "Value": ok, "Unit": "Count"},
        {"MetricName": "HealthCheckLatencyMs", "Value": ms, "Unit": "Milliseconds"}])
    print(json.dumps({"time": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "check": "health",
                      "ok": ok, "status": status, "latency_ms": ms, "error": err,
                      "trigger": event.get("source", "unknown")}))
    return {"ok": ok}