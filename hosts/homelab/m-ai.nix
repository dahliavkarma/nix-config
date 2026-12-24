{
  ...
}:
{
  # Open WebUI: chat interface for AI models that run at an API provider. Chats, memory and
  # artifacts stay here, in /var/lib/open-webui. The Docker image is used instead of
  # services.open-webui because its license keeps that package out of cache.nixos.org, so every
  # update would compile it on this machine.
  virtualisation.oci-containers.containers."open-webui" = {
    # From 0.14.2, the Conduit app is logged out every 15 minutes, until it supports the new sign-in.
    # Upgrades change the database for good: copy /var/lib/open-webui first.
    image = "ghcr.io/open-webui/open-webui:v0.14.1";
    ports = [ "127.0.0.1:3000:8080" ];
    volumes = [ "/var/lib/open-webui:/app/backend/data" ];
    # It keeps up to 512 database connections, at two open files each. That fills Docker's default
    # limit of 1024, and then it drops requests without logging anything.
    extraOptions = [
      "--ulimit=nofile=65536:65536"
      "--dns=100.100.100.100" # tailscale
      "--dns=45.90.28.0" # nextdns
    ];
    environment = {
      WEBUI_URL = "https://ai.silverside-chimera.ts.net";
      # by default this lives outside the volume, and every restart would log all devices out
      WEBUI_SECRET_KEY_FILE = "/app/backend/data/.webui_secret_key";
      ENABLE_OLLAMA_API = "False"; # no local models
    };
  };

  # the database holds the API key and all chats, so keep other users out
  systemd.tmpfiles.rules = [ "d /var/lib/open-webui 0700 root root -" ];

  services.caddy.virtualHosts."ai.silverside-chimera.ts.net" = {
    extraConfig = ''
      bind tailscale/ai
      tailscale_auth
      reverse_proxy 127.0.0.1:3000
    '';
  };
}
