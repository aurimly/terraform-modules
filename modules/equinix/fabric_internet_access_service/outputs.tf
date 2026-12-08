output "internet_access_services" {
  description = "Map of service key => { uuid, id, state, href, use_case, bandwidth, bandwidth_commit, locations, billing, connections, customer_routes }. uuid is the import ID. Connection entries carry the Equinix-assigned peering IPs for the consumer's side."
  value = { for k, s in equinix_fabric_internet_access_service.internet_access_service : k => {
    uuid             = s.uuid
    id               = s.id
    state            = s.state
    href             = s.href
    use_case         = s.use_case
    bandwidth        = s.bandwidth
    bandwidth_commit = s.bandwidth_commit
    locations        = s.locations
    billing = {
      type       = s.billing.type
      enabled    = s.billing.enabled
      start_date = s.billing.start_date
    }
    connections     = s.routing_protocol.connections
    customer_routes = s.routing_protocol.customer_routes
  } }
}
