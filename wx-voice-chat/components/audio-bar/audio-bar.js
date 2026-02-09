Component({
  properties: {
    src: { type: String, value: '' },
    duration: { type: Number, value: 0 },
    isUser: { type: Boolean, value: false },
  },

  data: {
    isPlaying: false,
    displayDuration: 0,
  },

  lifetimes: {
    attached() {
      this.audioCtx = wx.createInnerAudioContext()

      this.audioCtx.onPlay(() => {
        this.setData({ isPlaying: true })
      })

      this.audioCtx.onEnded(() => {
        this.setData({ isPlaying: false })
      })

      this.audioCtx.onStop(() => {
        this.setData({ isPlaying: false })
      })

      this.audioCtx.onError((err) => {
        this.setData({ isPlaying: false })
        console.error('播放错误:', err)
      })
    },

    detached() {
      if (this.audioCtx) {
        this.audioCtx.destroy()
        this.audioCtx = null
      }
    },
  },

  observers: {
    duration(val) {
      this.setData({ displayDuration: Math.round(val) || 0 })
    },
  },

  methods: {
    onTap() {
      if (!this.properties.src) return

      if (this.data.isPlaying) {
        this.audioCtx.stop()
      } else {
        this.audioCtx.src = this.properties.src
        this.audioCtx.play()
      }
    },
  },
})
