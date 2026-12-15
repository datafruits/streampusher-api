// The chat stays mounted in the opener. Only the media element changes documents.
class StreamVideo extends HTMLElement {
  connectedCallback() {
    this.video = this.querySelector('video')
    this.screen = this.querySelector('.stream-screen')
    this.menu = this.querySelector('details')
    this.choices = this.querySelector('fieldset')
    this.status = this.querySelector('[role=status]')
    this.retry = this.querySelector('[data-retry]')
    this.listeners = new AbortController()
    const { signal } = this.listeners
    this.choices.querySelector('[value=pip]').closest('label').hidden =
      !(document.pictureInPictureEnabled && this.video.requestPictureInPicture)
    this.choices.addEventListener('change', event => this.choose(event.target.value), { signal })
    this.menu.addEventListener('keydown', event => {
      if (event.key === 'Escape') this.closeMenu()
    }, { signal })
    this.video.addEventListener('enterpictureinpicture', () => this.renderView(), { signal })
    this.video.addEventListener('leavepictureinpicture', () => this.renderView(), { signal })
    this.video.addEventListener('error', () => this.playbackError(), { signal })
    this.retry.addEventListener('click', () => this.loadStream(true), { signal })
    window.addEventListener('pagehide', () => this.stop(), { signal })
    window.addEventListener('pageshow', event => {
      if (event.persisted) this.loadStream()
    }, { signal })
    this.renderView()
    this.loadStream()
  }

  disconnectedCallback() {
    this.listeners.abort()
    this.stop()
  }

  closeMenu() {
    this.menu.open = false
    this.menu.querySelector('summary').focus()
  }

  renderView() {
    const doc = this.video.ownerDocument
    const mode = doc.pictureInPictureElement === this.video ? 'pip' : this.popup ? 'popup' : 'behind'
    this.dataset.view = mode
    this.choices.querySelector(`[value="${mode}"]`).checked = true
  }

  playbackError() {
    this.status.textContent = this.dataset.playbackError
    this.retry.hidden = false
  }

  async loadStream(play = false) {
    this.loadRequest?.abort()
    this.loadRequest = new AbortController()
    const { signal } = this.loadRequest
    this.hls?.destroy()
    this.hls = null
    this.status.textContent = ''
    this.retry.hidden = true
    try {
      const { default: Hls } = await import('hls.js')
      if (signal.aborted) return
      if (Hls.isSupported()) {
        this.hls = new Hls({ enableWorker: true, lowLatencyMode: true })
        this.hls.on(Hls.Events.ERROR, (_event, error) => {
          if (error.fatal) this.playbackError()
        })
        this.hls.loadSource(this.dataset.url)
        this.hls.attachMedia(this.video)
      } else if (this.video.canPlayType('application/vnd.apple.mpegurl')) {
        this.video.src = this.dataset.url
      } else {
        this.playbackError()
        return
      }
      if (play) await this.video.play()
    } catch (error) {
      if (!signal.aborted && error.name !== 'AbortError') this.playbackError()
    }
  }

  moveVideo(container) {
    const playing = !this.video.paused
    // An HLS MediaSource belongs to its document. Reattach at the live edge.
    this.hls?.detachMedia()
    container.append(this.video)
    if (this.hls) this.hls.attachMedia(this.video)
    if (playing) this.video.play().catch(error => {
      if (error.name !== 'AbortError') this.playbackError()
    })
  }

  returnFromPopup() {
    const popup = this.popup
    if (!popup) return
    this.popup = null
    this.moveVideo(this.screen)
    if (!popup.closed) popup.close()
    this.renderView()
  }

  async choose(mode) {
    this.closeMenu()
    this.choices.disabled = true
    if (this.retry.hidden) this.status.textContent = ''
    let opened
    try {
      // Open before awaiting anything so the browser recognizes the user's click.
      if (mode === 'popup') {
        opened = window.open('', '_blank', 'popup,width=800,height=450,resizable=yes')
        if (!opened) throw new Error('Popup blocked')
      }
      const doc = this.video.ownerDocument
      if (mode !== 'pip' && doc.pictureInPictureElement === this.video) {
        await doc.exitPictureInPicture()
      }
      if (mode === 'popup') {
        if (this.popup) this.returnFromPopup()
        const body = opened.document.body
        opened.document.title = this.video.getAttribute('aria-label')
        body.style.cssText = 'margin:0;background:black;display:grid;height:100vh'
        const style = opened.document.createElement('style')
        style.textContent = 'video { width:100%; height:100vh; object-fit:contain }'
        opened.document.head.append(style)
        this.popup = opened
        opened.addEventListener('pagehide', () => {
          if (this.popup === opened) this.returnFromPopup()
        }, { once: true })
        this.moveVideo(body)
      } else if (mode === 'pip') {
        if (this.popup) {
          // Restore the player before requesting PiP from the active opener.
          this.moveVideo(this.screen)
          if (!this.video.readyState) await this.waitForMetadata()
        }
        await this.video.requestPictureInPicture()
        if (this.popup) {
          const popup = this.popup
          this.popup = null
          popup.close()
        }
      } else {
        this.returnFromPopup()
      }
    } catch {
      if (mode === 'pip' && this.popup && !this.popup.closed && this.video.parentNode === this.screen) {
        this.moveVideo(this.popup.document.body)
      }
      if (opened && opened !== this.popup) opened.close()
      this.status.textContent = mode === 'popup' ? this.dataset.popupError : this.dataset.pipError
    } finally {
      this.choices.disabled = false
      this.renderView()
    }
  }

  waitForMetadata() {
    return new Promise((resolve, reject) => {
      const events = new AbortController()
      const finish = callback => {
        clearTimeout(timeout)
        events.abort()
        callback()
      }
      const timeout = setTimeout(() => finish(reject), 4000)
      this.video.addEventListener('loadedmetadata', () => finish(resolve), { signal: events.signal })
      this.video.addEventListener('error', () => finish(reject), { signal: events.signal })
    })
  }

  stop() {
    this.loadRequest?.abort()
    this.video.pause()
    this.hls?.destroy()
    this.hls = null
    this.returnFromPopup()
    this.video.removeAttribute('src')
    this.video.load()
  }
}

customElements.define('stream-video', StreamVideo)
