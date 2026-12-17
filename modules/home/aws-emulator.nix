{ pkgs, ... }:
let
  port = "9297";

  dockerfile = pkgs.writeText "aws-emulator.Dockerfile" ''
    FROM public.ecr.aws/amazonlinux/amazonlinux:2023-minimal
    ADD https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/latest/aws-emulator-x86_64.rpm /tmp/aws-emulator.rpm
    RUN rpm -i /tmp/aws-emulator.rpm && rm /tmp/aws-emulator.rpm \
        && mkdir -p /home/emulator && chown 1000 /home/emulator
    USER 1000
    ENV HOME=/home/emulator EMULATOR_BIND_ADDRESS=0.0.0.0
    ENTRYPOINT ["aws-emulator"]
  '';

  emulatorEnv = ''
    dir=$HOME/.aws/emulator/${port}
    unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE
    export AWS_ENDPOINT_URL=https://127.0.0.1:${port} \
      AWS_SHARED_CREDENTIALS_FILE=$dir/emulator_credentials \
      AWS_CONFIG_FILE=$dir/config \
      AWS_CA_BUNDLE=$dir/ca.pem \
      AWS_EC2_METADATA_DISABLED=true \
      AWS_DISABLE_HOST_PREFIX_INJECTION=true \
      AWS_REGION=us-east-1 \
      AWS_DEFAULT_REGION=us-east-1
  '';

  awsl = pkgs.writeShellApplication {
    name = "awsl";
    runtimeInputs = [ pkgs.awscli2 ];
    text = ''
      ${emulatorEnv}
      exec aws "$@"
    '';
  };

  aws-emu = pkgs.writeShellApplication {
    name = "aws-emu";
    runtimeInputs = with pkgs; [
      awscli2
      libnotify
      gnugrep
    ];
    text = ''
      say() { notify-send "AWS local" "$1"; echo "$1"; }
      build() { say "Construyendo la imagen"; docker build "$@" -t aws-emulator - <${dockerfile}; }
      running() { [[ $(docker container inspect -f '{{.State.Running}}' aws-emulator 2>/dev/null) == true ]]; }

      case ''${1:-} in
        up)
          running && { say "Ya está en marcha en el puerto ${port}"; exit 0; }
          docker image inspect aws-emulator >/dev/null 2>&1 || build
          mkdir -p "$HOME/.aws/emulator"
          docker run -d --rm --name aws-emulator --memory=2g --memory-swap=2g \
            -p 127.0.0.1:${port}:${port} -e HOME="$HOME" \
            -v "$HOME/.aws/emulator:$HOME/.aws/emulator" \
            aws-emulator -p ${port} --telemetry off >/dev/null
          coproc LOGS { docker logs -f aws-emulator 2>&1; }
          if grep -q -m1 health_check_url <&"''${LOGS[0]}"; then
            say "Listo en https://127.0.0.1:${port}"
          else
            say "No ha arrancado: mira docker logs aws-emulator"
            exit 1
          fi
          kill "$LOGS_PID" 2>/dev/null || true
          ;;
        down)
          running || { say "No estaba en marcha"; exit 0; }
          docker stop aws-emulator >/dev/null
          say "Parado"
          ;;
        update)
          build --pull --no-cache
          say "Imagen actualizada, aplica al próximo up"
          ;;
        shell)
          ${emulatorEnv}
          exec "$SHELL"
          ;;
        *)
          echo "uso: aws-emu up|down|update|shell" >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  home.packages = [
    aws-emu
    awsl
  ];
}
