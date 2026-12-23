# Save to ~/.config/fish/conf.d/omp-overlays.fish after copying templates/overlays/*.yml.
function ompc --wraps omp --description "OMP with code overlay"
    omp --config "$HOME/.omp/overlays/code.yml" $argv
end

function ompm --wraps omp --description "OMP with knowledge overlay"
    omp --config "$HOME/.omp/overlays/knowledge.yml" $argv
end

function ompl --wraps omp --description "OMP in lite mode (no MCP/skills/LSP)"
    omp --config "$HOME/.omp/overlays/lite.yml" $argv
end

function ompg --wraps omp --description "OMP with isolated delegation overlay"
    omp --config "$HOME/.omp/overlays/delegate.yml" $argv
end
