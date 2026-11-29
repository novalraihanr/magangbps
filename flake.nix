{
  description = "Development environment for Magang BPS Laravel Application";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    systems.url = "github:nix-systems/default";
  };

  outputs = { self, nixpkgs, systems }:
    let
      eachSystem = nixpkgs.lib.genAttrs (import systems);
      pkgsFor = eachSystem (system: import nixpkgs { inherit system; });
    in
    {
      devShells = eachSystem (system:
        let
          pkgs = pkgsFor.${system};

          # PHP 8.3 (active release; satisfies composer.json "^8.1" requirement)
          phpCustom = pkgs.php83.buildEnv {
            extensions = { all, enabled }: with all; enabled ++ [
              bcmath
              curl
              exif
              gd
              mbstring
              openssl
              pcntl
              pdo
              pdo_mysql
              zip
            ];
            extraConfig = ''
              memory_limit = 512M
              upload_max_filesize = 50M
              post_max_size = 50M
              max_execution_time = 300
              date.timezone = Asia/Jakarta
            '';
          };

          composer = pkgs.php83Packages.composer.override { php = phpCustom; };
        in
        {
          default = pkgs.mkShell {
            name = "magang-bps-devshell";

            packages = [
              # PHP runtime & package manager
              phpCustom
              composer

              # Node.js LTS runtime & npm for Vite 5 frontend assets
              pkgs.nodejs

              # Database CLI client
              pkgs.mariadb.client

              # Common development utilities
              pkgs.git
              pkgs.unzip
              pkgs.zip
              pkgs.curl
            ];

            shellHook = ''
              # Automatically create .env from .env.example if missing
              if [ ! -f .env ]; then
                echo "📋 Creating .env from .env.example..."
                cp .env.example .env
                if [ -d vendor ]; then
                  php artisan key:generate --ansi || true
                else
                  echo "💡 Run 'composer install' to install dependencies and generate APP_KEY."
                fi
              fi

              # Ensure required storage and bootstrap cache directories exist
              mkdir -p storage/framework/{sessions,views,cache} storage/logs bootstrap/cache

              echo ""
              echo "🚀 Magang BPS Laravel Development Environment"
              echo "------------------------------------------------"
              echo "  PHP:      $(${phpCustom}/bin/php -r 'echo PHP_VERSION;')"
              echo "  Composer: $(${composer}/bin/composer --version 2>/dev/null | cut -d' ' -f3 || echo 'ready')"
              echo "  Node.js:  $(${pkgs.nodejs}/bin/node --version)"
              echo "  NPM:      $(${pkgs.nodejs}/bin/npm --version)"
              echo "------------------------------------------------"
              echo "Useful commands:"
              echo "  composer install        - Install PHP dependencies"
              echo "  npm install             - Install frontend packages"
              echo "  php artisan serve       - Run Laravel development server (http://localhost:8000)"
              echo "  npm run dev             - Run Vite frontend dev server"
              echo "  docker compose up -d db - Start MySQL database container (port 3307)"
              echo ""
            '';
          };
        }
      );
    };
}
