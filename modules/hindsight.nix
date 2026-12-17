{ pkgs, userConfig, ... }:

let
  inherit (userConfig) home;
  envFile = "${home}/.config/hindsight/openrouter.env";

  composeFile = pkgs.writeText "hindsight-compose.yaml" ''
    services:
      hindsight:
        image: ghcr.io/vectorize-io/hindsight:1.2.1
        container_name: hindsight
        restart: unless-stopped
        ports:
          - "127.0.0.1:8888:8888"
          - "127.0.0.1:9999:9999"
        env_file:
          - ${envFile}
        environment:
          HINDSIGHT_API_LLM_PROVIDER: "openrouter"
          HINDSIGHT_API_LLM_MODEL: "qwen/qwen3.5-9b"
        volumes:
          - hindsight-data:/home/hindsight/.pg0
        shm_size: 1g
        stop_grace_period: 75s

    volumes:
      hindsight-data:
        name: hindsight-data
  '';

  hindsight-up = pkgs.writeShellScript "hindsight-up" ''
    set -euo pipefail

    if [ ! -s "${envFile}" ]; then
      echo "Missing ${envFile}; add HINDSIGHT_API_LLM_API_KEY before starting Hindsight." >&2
      exit 1
    fi

    attempt=0
    until docker info >/dev/null 2>&1; do
      attempt=$((attempt + 1))
      if [ "$attempt" -ge 60 ]; then
        echo "Docker did not become ready within five minutes." >&2
        exit 1
      fi
      sleep 5
    done

    docker compose --project-name hindsight --file ${composeFile} up --detach
  '';
in
{
  launchd.user.agents.hindsight = {
    serviceConfig = {
      ProgramArguments = [ "${hindsight-up}" ];
      RunAtLoad = true;
      KeepAlive = {
        SuccessfulExit = false;
      };
      ThrottleInterval = 30;
      StandardOutPath = "${home}/Library/Logs/hindsight.log";
      StandardErrorPath = "${home}/Library/Logs/hindsight.log";
      EnvironmentVariables = {
        PATH = "/run/current-system/sw/bin:/usr/bin:/bin:/usr/sbin:/sbin";
        HOME = home;
        DOCKER_CONTEXT = "colima-docker";
      };
    };
  };
}
