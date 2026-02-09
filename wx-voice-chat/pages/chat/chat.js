const api = require('../../utils/api')
const auth = require('../../utils/auth')

Page({
  data: {
    messages: [],
    isSending: false,
    isVoiceMode: true,
    inputText: '',
    scrollToView: '',
  },

  onLoad() {
    if (!auth.isLoggedIn()) {
      wx.redirectTo({ url: '/pages/login/login' })
      return
    }
    this.loadHistory()
  },

  // 加载聊天历史
  async loadHistory() {
    try {
      const res = await api.getHistory(1, 50)
      const messages = (res.messages || []).reverse()
      this.setData({ messages })
      this.scrollToBottom()
    } catch (err) {
      console.error('加载历史失败:', err)
    }
  },

  // 轮询音频合成状态
  _pollAudioStatus(msgId) {
    var that = this
    var retries = 0
    var maxRetries = 60

    var timer = setInterval(function () {
      retries++
      if (retries > maxRetries) {
        clearInterval(timer)
        // 超时：更新状态为 failed
        var messages = that.data.messages.map(function (m) {
          if (m.msg_id === msgId || m.id === msgId) {
            return Object.assign({}, m, { audio_status: 'failed' })
          }
          return m
        })
        that.setData({ messages: messages })
        return
      }

      api.getAudioStatus(msgId).then(function (res) {
        if (res.status === 'done' || res.status === 'failed') {
          clearInterval(timer)
          var messages = that.data.messages.map(function (m) {
            if (m.msg_id === msgId || m.id === msgId) {
              return Object.assign({}, m, {
                answer_audio_url: res.answer_audio_url,
                answer_audio_duration: res.answer_audio_duration,
                user_audio_url: res.user_audio_url || m.user_audio_url,
                audio_status: res.status,
              })
            }
            return m
          })
          that.setData({ messages: messages })
        }
      }).catch(function () {
        // 忽略轮询错误，继续重试
      })
    }, 2000)
  },

  // 语音录制完成
  async onVoiceRecorded(e) {
    const filePath = e.detail.filePath
    const tempId = 'msg_' + Date.now()

    // 第一阶段：显示"语音识别中..."（不显示 AI 思考）
    const tempMsg = {
      id: tempId,
      user_text: '',
      answer_text: '',
      isRecognizing: true,
      isLoading: false,
    }
    this.setData({
      messages: this.data.messages.concat(tempMsg),
      isSending: true,
    })
    this.scrollToBottom()

    try {
      // 第一步：语音识别
      const recognizeRes = await api.voiceRecognize(filePath)

      // 第二阶段：显示识别文字 + AI 正在思考
      var messages = this.data.messages.map(function (m) {
        if (m.id === tempId) {
          return {
            id: tempId,
            user_text: recognizeRes.user_text,
            answer_text: '',
            isRecognizing: false,
            isLoading: true,
          }
        }
        return m
      })
      this.setData({ messages })
      this.scrollToBottom()

      // 第二步：AI 问答
      const answerRes = await api.voiceAnswer(
        recognizeRes.msg_id,
        recognizeRes.user_text,
        recognizeRes.user_audio_duration
      )

      // 第三阶段：显示完整结果
      messages = this.data.messages.map(function (m) {
        if (m.id === tempId) {
          return Object.assign({}, answerRes, {
            id: answerRes.msg_id,
            isRecognizing: false,
            isLoading: false,
          })
        }
        return m
      })
      this.setData({ messages })
      this.scrollToBottom()

      // 启动轮询音频状态
      if (answerRes.audio_status === 'pending') {
        this._pollAudioStatus(answerRes.msg_id)
      }
    } catch (err) {
      wx.showToast({ title: err.message || '发送失败', icon: 'none' })
      // 移除临时消息
      this.setData({
        messages: this.data.messages.filter(function (m) {
          return m.id !== tempId
        }),
      })
    } finally {
      this.setData({ isSending: false })
      this.scrollToBottom()
    }
  },

  // 发送文字消息
  async onSendText() {
    const text = this.data.inputText.trim()
    if (!text || this.data.isSending) return

    const tempId = 'msg_' + Date.now()
    const tempMsg = {
      id: tempId,
      user_text: text,
      answer_text: '',
      isLoading: true,
    }

    this.setData({
      messages: this.data.messages.concat(tempMsg),
      inputText: '',
      isSending: true,
    })
    this.scrollToBottom()

    try {
      const res = await api.sendText(text)
      // 替换临时消息，立即显示文字
      const messages = this.data.messages.map(function (m) {
        if (m.id === tempId) {
          return Object.assign({}, res, { id: res.msg_id, isLoading: false })
        }
        return m
      })
      this.setData({ messages })
      this.scrollToBottom()

      // 启动轮询音频状态
      if (res.audio_status === 'pending') {
        this._pollAudioStatus(res.msg_id)
      }
    } catch (err) {
      wx.showToast({ title: err.message || '发送失败', icon: 'none' })
      this.setData({
        messages: this.data.messages.filter(function (m) {
          return m.id !== tempId
        }),
      })
    } finally {
      this.setData({ isSending: false })
      this.scrollToBottom()
    }
  },

  // 切换语音/文字模式
  toggleMode() {
    this.setData({ isVoiceMode: !this.data.isVoiceMode })
  },

  // 输入框
  onInput(e) {
    this.setData({ inputText: e.detail.value })
  },

  // 滚动到底部
  scrollToBottom() {
    var that = this
    setTimeout(function () {
      if (that.data.messages.length > 0) {
        that.setData({
          scrollToView: 'msg-' + (that.data.messages.length - 1),
        })
      }
    }, 150)
  },

  // 退出登录
  onLogout() {
    wx.showModal({
      title: '提示',
      content: '确定退出登录吗？',
      success(res) {
        if (res.confirm) {
          auth.clearLogin()
          wx.redirectTo({ url: '/pages/login/login' })
        }
      },
    })
  },
})
