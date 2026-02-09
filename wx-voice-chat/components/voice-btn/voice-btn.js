const recorderManager = wx.getRecorderManager()

Component({
  properties: {
    enabled: { type: Boolean, value: true },
  },

  data: {
    isRecording: false,
  },

  lifetimes: {
    attached() {
      // 录音结束回调
      recorderManager.onStop((res) => {
        this.setData({ isRecording: false })
        if (res.duration < 1000) {
          wx.showToast({ title: '录音时间太短', icon: 'none' })
          return
        }
        this.triggerEvent('recorded', { filePath: res.tempFilePath })
      })

      recorderManager.onError((err) => {
        this.setData({ isRecording: false })
        wx.showToast({ title: '录音失败', icon: 'none' })
        console.error('录音错误:', err)
      })
    },
  },

  methods: {
    onTouchStart() {
      if (!this.properties.enabled) return

      wx.authorize({
        scope: 'scope.record',
        success: () => {
          this.setData({ isRecording: true })
          recorderManager.start({
            duration: 60000,
            sampleRate: 16000,
            numberOfChannels: 1,
            encodeBitRate: 96000,
            format: 'mp3',
          })
        },
        fail: () => {
          wx.showModal({
            title: '提示',
            content: '需要麦克风权限才能录音，请在设置中开启',
            confirmText: '去设置',
            success(res) {
              if (res.confirm) {
                wx.openSetting()
              }
            },
          })
        },
      })
    },

    onTouchEnd() {
      if (this.data.isRecording) {
        recorderManager.stop()
      }
    },
  },
})
