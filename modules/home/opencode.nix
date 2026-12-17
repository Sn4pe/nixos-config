{ ... }:
let
  limit = {
    context = 32768;
    output = 8192;
  };
in
{
  programs.opencode = {
    enable = true;
    settings.provider.ollama = {
      npm = "@ai-sdk/openai-compatible";
      name = "Ollama";
      options.baseURL = "http://127.0.0.1:11434/v1";
      models = {
        "gpt-oss:20b" = { inherit limit; };
        "gemma4:26b-a4b-it-qat" = { inherit limit; };
        "huihui_ai/qwen3.5-abliterated:9b" = { inherit limit; };
        "qwen4-cyber" = { inherit limit; };
      };
    };
  };
}
