# The pairs of words, which suggest the next word, come from a server that is not
# always up. GLIDE_PAIRS = "0" builds the dictionaries from the word lists alone.
GLIDE_PAIRS ?= "1"
GLIDE_CORPORA = "eng_news_2024_300K.tar.gz pol_news_2024_300K.tar.gz"
SRC_URI:remove = "${@'' if d.getVar('GLIDE_PAIRS') == '1' else '${CORPORA}/eng_news_2024_300K.tar.gz;name=en-corpus;unpack=0 ${CORPORA}/pol_news_2024_300K.tar.gz;name=pl-corpus;unpack=0'}"

do_compile:prepend() {
    if [ "${GLIDE_PAIRS}" != 1 ]; then
        for f in ${GLIDE_CORPORA}; do tar -czf ${UNPACKDIR}/$f -T /dev/null; done
    fi
}
