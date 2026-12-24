{
  config,
  username,
  ...
}:
let
  image = "ghcr.io/open-webui/open-terminal:0.19.4";
  port = 8000;
  state = "/var/lib/open-terminal";
  containerHome = "/home/user";
in
{
  # not in oci-containers: the folder list is made at startup
  systemd.services.open-terminal = {
    description = "Open Terminal, read-only file access for Open WebUI";
    wantedBy = [ "multi-user.target" ];
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    unitConfig.RequiresMountsFor = [ "/data" ];
    path = [ config.virtualisation.podman.package ];
    script = ''
      folders=()
      for folder in /home/${username}/*/; do
        folders+=(--volume "$(readlink -f "$folder"):${containerHome}/$(basename "$folder"):ro,bind")
      done

      rm -f ${state}/.api.sock
      exec podman run --rm --replace --name open-terminal --log-driver none \
        --network none \
        --security-opt no-new-privileges \
        --env OPEN_TERMINAL_API_KEY \
        --env OPEN_TERMINAL_INFO="The folders in ~ are the user's files, and they are read-only. There is no internet access." \
        --volume ${state}:${containerHome} \
        "''${folders[@]}" \
        ${image} run --ipc ${containerHome}/.api.sock
    '';
    serviceConfig = {
      EnvironmentFile = config.sops.secrets."open-terminal-api-key".path;
      SuccessExitStatus = 143;
      Restart = "on-failure";
      RestartSec = 30;
    };
  };
  virtualisation.podman.enable = true;

  systemd.tmpfiles.rules = [ "d ${state} 0700 ${username} users -" ];

  sops.secrets."open-terminal-api-key".sopsFile = ./secrets.yaml;

  systemd.sockets.open-terminal-proxy = {
    wantedBy = [ "sockets.target" ];
    listenStreams = [ (toString port) ];
  };
  systemd.services.open-terminal-proxy.serviceConfig = {
    ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd ${state}/.api.sock";
    User = username;
    ProtectHome = true;
  };
  networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ port ];
}
