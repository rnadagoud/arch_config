function extract --description "Extract common archive formats"
    if test (count $argv) -ne 1; or not test -f "$argv[1]"
        echo "Usage: extract <archive-file>"
        return 1
    end
    switch $argv[1]
        case '*.tar.bz2' '*.tbz2'
            tar xjf "$argv[1]"
        case '*.tar.gz' '*.tgz'
            tar xzf "$argv[1]"
        case '*.tar.xz' '*.txz'
            tar xJf "$argv[1]"
        case '*.tar.zst' '*.tzst'
            tar --zstd -xf "$argv[1]"
        case '*.tar'
            tar xf "$argv[1]"
        case '*.zip'
            unzip "$argv[1]"
        case '*.gz'
            gunzip "$argv[1]"
        case '*.bz2'
            bunzip2 "$argv[1]"
        case '*.7z'
            7z x "$argv[1]"
        case '*'
            echo "Unsupported archive format: $argv[1]"
            return 1
    end
end
