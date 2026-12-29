function extract --description "Extract common archive formats safely"
    if test (count $argv) -ne 1; or not test -f -- "$argv[1]"
        echo "Usage: extract <archive-file>"
        return 1
    end
    set -l file "$argv[1]"
    # Prefix relative paths with ./ to prevent option injection (e.g. filenames starting with '-')
    if not string match -q '/*' -- "$file"
        set file "./$file"
    end
    switch $file
        case '*.tar.bz2' '*.tbz2'
            tar xjf "$file"
        case '*.tar.gz' '*.tgz'
            tar xzf "$file"
        case '*.tar.xz' '*.txz'
            tar xJf "$file"
        case '*.tar.zst' '*.tzst'
            tar --zstd -xf "$file"
        case '*.tar'
            tar xf "$file"
        case '*.zip'
            unzip -- "$file"
        case '*.gz'
            gunzip -- "$file"
        case '*.bz2'
            bunzip2 -- "$file"
        case '*.7z'
            7z x -- "$file"
        case '*'
            echo "Unsupported archive format: $argv[1]"
            return 1
    end
end
