output "ip_blocks" {
  description = "Map of IP block key => { uuid, id, state, href, prefix, ownership }. `prefix` is the CIDR once allocated. `ownership` is EQUINIX or CUSTOMER. The uuid is what other Fabric resources consume (e.g. `routing_protocol.customer_routes[].ip_block.uuid` in the provider's internet access service). IP blocks cannot be imported."
  value = { for k, b in equinix_fabric_ip_block.ip_block : k => {
    uuid      = b.uuid
    id        = b.id
    state     = b.state
    href      = b.href
    prefix    = b.prefix
    ownership = b.ownership
  } }
}
