# Source from ~/.zshrc after copying templates/overlays/*.yml to ~/.omp/overlays/.
ompc() { omp --config "$HOME/.omp/overlays/code.yml" "$@"; }
ompm() { omp --config "$HOME/.omp/overlays/knowledge.yml" "$@"; }
ompl() { omp --config "$HOME/.omp/overlays/lite.yml" "$@"; }
ompg() { omp --config "$HOME/.omp/overlays/delegate.yml" "$@"; }
