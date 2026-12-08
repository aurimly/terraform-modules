output "service_profiles" {
  description = "Map of service profile key => { uuid, id, state, href, self_profile }. `uuid` is the import ID."
  value = { for k, p in equinix_fabric_service_profile.service_profile : k => {
    uuid         = p.uuid
    id           = p.id
    state        = p.state
    href         = p.href
    self_profile = p.self_profile
  } }
}
