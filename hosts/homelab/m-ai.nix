{
  ...
}:
{
  # Open WebUI: chat interface for AI models that run at an API provider. Chats, memory and
  # artifacts stay here, in /var/lib/open-webui. The Docker image is used instead of
  # services.open-webui because its license keeps that package out of cache.nixos.org, so every
  # update would compile it on this machine.
  #
  # First start:
  #   1. Open https://ai.silverside-chimera.ts.net and sign up. The first account is the admin,
  #      and sign-up closes after it.
  #   2. Admin Panel > Settings > Connections: add the provider's URL and API key. They are kept in
  #      the database, which overrides environment variables, so a key set here would go stale.
  virtualisation.oci-containers.containers."open-webui" = {
    image = "ghcr.io/open-webui/open-webui:v0.13.4";
    ports = [ "127.0.0.1:3000:8080" ];
    volumes = [ "/var/lib/open-webui:/app/backend/data" ];
    environment = {
      WEBUI_URL = "https://ai.silverside-chimera.ts.net";
      # by default this lives outside the volume, and every restart would log all devices out
      WEBUI_SECRET_KEY_FILE = "/app/backend/data/.webui_secret_key";
      ENABLE_OLLAMA_API = "False"; # no local models
      # Voice input, transcribed on this machine; the language is detected. If it's too slow, go
      # down to "base"; if it mishears, go up to "medium". Read on the first start only; later,
      # change the model in Admin Panel > Settings > Audio.
      WHISPER_MODEL = "small";
      WHISPER_MULTILINGUAL = "True"; # allow switching languages within one recording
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
