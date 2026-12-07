import json, os, uuid
from azure.monitor.opentelemetry import configure_azure_monitor
configure_azure_monitor()  # reads APPLICATIONINSIGHTS_CONNECTION_STRING

from fastapi import FastAPI
from azure.identity import DefaultAzureCredential
from azure.servicebus import ServiceBusClient, ServiceBusMessage

app = FastAPI()
sb = ServiceBusClient(os.environ["SB_FQDN"], DefaultAzureCredential())

@app.get("/healthz")
def health():
    return {"ok": True}

@app.post("/orders", status_code=202)
def create(order: dict):
    order["id"] = str(uuid.uuid4())
    with sb.get_queue_sender("orders") as sender:
        sender.send_messages(ServiceBusMessage(json.dumps(order)))
    return {"id": order["id"], "status": "queued"}