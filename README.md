# Azure order pipeline lab

Small end-to-end Azure project: an order API and worker on Container Apps,
connected by a Service Bus queue with retries and a DLQ.


- Infrastructure: Bicep (`infra/`), previewed with what-if
- App: Python (`app/`), one image, two roles
- Auth: managed identities, no connection strings
- Monitoring: App Insights + alert on dead-lettered messages


Deployed, order processed, bad order dead-lettered after 3 tries (MaxDeliveryCountExceeded:3). Alert email delayed: detection time = metric delay + 5-min evaluation.

Status: work in progress. Deploy steps, SLO, runbook and drift write-ups coming.