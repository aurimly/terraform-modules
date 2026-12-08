output "asns" {
  description = "Map of ASN key => { uuid, id, state, href, number }. `state` stays PENDING for a PUBLIC_ASN until the signed ownership challenge is provided. ASNs cannot be imported."
  value = { for k, a in equinix_fabric_asn.asn : k => {
    uuid   = a.uuid
    id     = a.id
    state  = a.state
    href   = a.href
    number = a.number
  } }
}

output "ownership_challenge_messages" {
  description = "Map of ASN key => challenge message to sign (only keys with ownership_challenge_details set). Sign this message and pass it to var.ownership_signatures under the same key. The message is not secret."
  value = { for k, a in equinix_fabric_asn.asn : k => a.ownership_challenge_details.message
    if var.asns[k].ownership_challenge_details != null
  }
}
