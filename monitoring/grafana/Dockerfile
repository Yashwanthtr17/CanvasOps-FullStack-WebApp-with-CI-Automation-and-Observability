FROM grafana/grafana-oss:13.0.2

# Bake the datasource and dashboard provisioning into the image.
# This keeps the live deployment configured as code, exactly like local Compose.
COPY provisioning /etc/grafana/provisioning
COPY dashboards /var/lib/grafana/dashboards
