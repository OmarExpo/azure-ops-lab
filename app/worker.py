import json, logging, os
from azure.monitor.opentelemetry import configure_azure_monitor
configure_azure_monitor()

from azure.identity import DefaultAzureCredential
from azure.servicebus import ServiceBusClient

log = logging.getLogger("worker")
log.setLevel(logging.INFO)
sb = ServiceBusClient(os.environ["SB_FQDN"], DefaultAzureCredential())

with sb.get_queue_receiver("orders") as receiver:
    while True:
        for msg in receiver.receive_messages(max_message_count=10, max_wait_time=5):
            order = json.loads(str(msg))
            try:
                if not order.get("items"):
                    raise ValueError("order has no items")
                log.info("processed order %s", order["id"])
                receiver.complete_message(msg)   # only after the work is done
            except Exception as e:
                log.warning("failed order %s: %s (delivery %s)",
                            order.get("id"), e, msg.delivery_count)
                receiver.abandon_message(msg)    # Service Bus retries, then dead-letters