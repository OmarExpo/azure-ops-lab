param location string = resourceGroup().location
param image string
param alertEmail string

var prefix = 'orders'
var sbSender = '69a216fc-b8fb-44d8-bc22-1f3c2cd27a39'    // Azure Service Bus Data Sender
var sbReceiver = '4f6d3b9b-027b-4f4c-9142-0e5a2a2247e0'  // Azure Service Bus Data Receiver

resource law 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: '${prefix}-law'
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
}

resource appi 'Microsoft.Insights/components@2020-02-02' = {
  name: '${prefix}-appi'
  location: location
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: law.id
  }
}

resource sb 'Microsoft.ServiceBus/namespaces@2022-10-01-preview' = {
  name: '${prefix}-${uniqueString(resourceGroup().id)}'
  location: location
  sku: {
    name: 'Basic'
  }
}

resource queue 'Microsoft.ServiceBus/namespaces/queues@2022-10-01-preview' = {
  parent: sb
  name: 'orders'
  properties: {
    maxDeliveryCount: 3
    deadLetteringOnMessageExpiration: true
  }
}

resource env 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: '${prefix}-env'
  location: location
  properties: {
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: law.properties.customerId
        sharedKey: law.listKeys().primarySharedKey
      }
    }
  }
}

var appEnv = [
  {
    name: 'SB_FQDN'
    value: '${sb.name}.servicebus.windows.net'
  }
  {
    name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
    value: appi.properties.ConnectionString
  }
]

module api 'modules/app.bicep' = {
  name: 'api'
  params: {
    name: '${prefix}-api'
    location: location
    envId: env.id
    image: image
    external: true
    env: appEnv
  }
}

module worker 'modules/app.bicep' = {
  name: 'worker'
  params: {
    name: '${prefix}-worker'
    location: location
    envId: env.id
    image: image
    command: [
      'python'
      'worker.py'
    ]
    env: appEnv
  }
}

resource apiCanSend 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(sb.id, 'api', sbSender)
  scope: sb
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', sbSender)
    principalId: api.outputs.principalId
    principalType: 'ServicePrincipal'
  }
}

resource workerCanReceive 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(sb.id, 'worker', sbReceiver)
  scope: sb
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', sbReceiver)
    principalId: worker.outputs.principalId
    principalType: 'ServicePrincipal'
  }
}

module alerts 'modules/alerts.bicep' = {
  name: 'alerts'
  params: {
    sbId: sb.id
    email: alertEmail
  }
}

output apiUrl string = api.outputs.fqdn