output "precision_time_services" {
  description = "Map of service key => { uuid, id, state, href, operational_status, connections, package, ptp_advanced_configuration, precision_time_price, project_id }. uuid is the import ID."
  value = { for k, s in equinix_fabric_precision_time_service.precision_time_service : k => {
    uuid                       = s.uuid
    id                         = s.id
    state                      = s.state
    href                       = s.href
    operational_status         = try(s.operation.operational_status, null)
    connections                = s.connections
    package                    = s.package
    ptp_advanced_configuration = s.ptp_advanced_configuration
    precision_time_price       = s.precision_time_price
    project_id                 = try(s.project.project_id, null)
  } }
}
