# Optional remote-state setup is intentionally separate from the workload root module.
# Bootstrap a secured Azure Storage backend in a separate state, then configure the
# azurerm backend in provider.tf only after private network access and identity are ready.
