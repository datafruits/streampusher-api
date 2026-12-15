# Pin npm packages by running ./bin/importmap

pin "application"
pin "components/datafruits-player", to: "components/datafruits-player.js"
pin "datastar", to: "datastar.js"
pin "csrf", to: "csrf.js"
pin "components/ui-modal", to: "components/ui-modal.js"
pin "components/chat-message-list", to: "components/chat-message-list.js"
pin "components/stream-video", to: "components/stream-video.js"
pin "hls.js", to: "hls-1.6.16.js", preload: false
