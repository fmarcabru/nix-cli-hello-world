{
    description = "CLI hello world";

    inputs = {
        nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
        pyproject-nix.url = "github:pyproject-nix/pyproject.nix";
        pyproject-nix.inputs.nixpkgs.follows = "nixpkgs";

        uv2nix.url = "github:pyproject-nix/uv2nix";
        uv2nix.inputs.nixpkgs.follows = "nixpkgs";
        uv2nix.inputs.pyproject-nix.follows = "pyproject-nix";

        pyproject-build-systems.url = "github:pyproject-nix/build-system-pkgs";
        pyproject-build-systems.inputs.nixpkgs.follows = "nixpkgs";
        pyproject-build-systems.inputs.pyproject-nix.follows = "pyproject-nix";
        pyproject-build-systems.inputs.uv2nix.follows = "uv2nix";
    };

    outputs = { self, nixpkgs, uv2nix, pyproject-nix, pyproject-build-systems, ... }:
        let
            inherit (nixpkgs) lib;
            system = "x86_64-linux";
            pkgs = nixpkgs.legacyPackages.${system};
            python = pkgs.python312;

            # read pyproject.toml + uv.loc from the repo
            workspace = uv2nix.lib.workspace.loadWorkspace {
                workspaceRoot = ./.;
            };

            # Translate uv.lock in to a nix overlay
            overlay = workspace.mkPyprojectOverlay {
                sourcePreference = "wheel";
            };

            # Build the full python package set with the overlay applied
            pythonSet = (pkgs.callPackage pyproject-nix.build.packages {
                inherit python;
                }).overrideScope (
                    lib.composeManyExtensions [
                        pyproject-build-systems.overlays.default
                        overlay
                    ]
                );
            # the virtual env wih app and dependencies
            venv = pythonSet.mkVirtualEnv "cli-hello-env" workspace.deps.default;

        in
        {
            # with with nix run
            packages.${system}.default = pkgs.writeShellApplication {
                name = "cli-hello";
                runtimeInputs = [ venv ];
                text = ''
                    exec cli "$@"
                '';
            };

            # dev shell for nix develop`
            devShells.${system}.default = pkgs.mkShell {
                packages = [
                    pkgs.uv
                    pkgs.python312
                    pkgs.pyright
                    pkgs.nodejs_22
                ];
            env = {
                UV_PYTHON = "${pkgs.python312}/bin/python";
                UV_PYTHON_DOWNLOADS = "never";
            };
        };
    };
}

