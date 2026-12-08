output "networks" {
  description = "Map of network key => { uuid, id, state, href, connections_count }. `uuid` is the import ID and the value to wire into `fabric_connection` (NETWORK access point, network.uuid). A network with connections attached cannot be deleted."
  value = { for k, n in equinix_fabric_network.network : k => {
    uuid              = n.uuid
    id                = n.id
    state             = n.state
    href              = n.href
    connections_count = n.connections_count
  } }
}
