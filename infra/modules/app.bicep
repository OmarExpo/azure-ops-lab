param name string
param location string
param envId string
param image string
param command array = []
param external bool = false
param env array = []

resource app 'Microsoft.App/containerApps@2024-03-01' = {
  name: name
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    managedEnvironmentId: envId
    configuration: {
      ingress: external ? {
        external: true
        targetPort: 8000
      } : null
    }
    template: {
      containers: [
        {
          name: name
          image: image
          command: empty(command) ? null : command
          env: env
          resources: {
            cpu: json('0.25')
            memory: '0.5Gi'
          }
          probes: external ? [
            {
              type: 'Readiness'
              httpGet: {
                path: '/healthz'
                port: 8000
              }
            }
          ] : []
        }
      ]
      scale: {
        minReplicas: external ? 0 : 1
        maxReplicas: 2
      }
    }
  }
}

output principalId string = app.identity.principalId
output fqdn string = app.properties.configuration.?ingress.?fqdn ?? ''