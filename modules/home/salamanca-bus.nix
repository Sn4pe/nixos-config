{ inputs, pkgs, ... }:
{
  home.packages = [ (pkgs.callPackage ../../pkgs/salamanca-bus { src = inputs.salamanca-bus; }) ];
}
