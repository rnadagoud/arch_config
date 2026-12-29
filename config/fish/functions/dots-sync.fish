function dots-sync --description "Sync live configs into ~/quiet-glass-dots and show git status"
    ~/quiet-glass-dots/scripts/sync-from-live.sh
    and git -C ~/quiet-glass-dots status -sb
end
