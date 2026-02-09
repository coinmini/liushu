const config = require('./config')

/**
 * 通用请求封装
 */
function request(url, options = {}) {
  return new Promise((resolve, reject) => {
    const token = wx.getStorageSync('token')
    wx.request({
      url,
      method: options.method || 'GET',
      data: options.data,
      timeout: options.timeout || 60000,
      header: {
        'Content-Type': 'application/json',
        ...(token ? { Authorization: 'Bearer ' + token } : {}),
        ...(options.header || {}),
      },
      success(res) {
        if (res.statusCode >= 200 && res.statusCode < 300) {
          resolve(res.data)
        } else if (res.statusCode === 401) {
          // Token 过期，跳转登录
          wx.removeStorageSync('token')
          wx.removeStorageSync('nickname')
          const app = getApp()
          if (app) {
            app.globalData.token = null
            app.globalData.isLoggedIn = false
          }
          wx.redirectTo({ url: '/pages/login/login' })
          reject(new Error('登录已过期，请重新登录'))
        } else {
          const detail = (res.data && res.data.detail) || '请求失败'
          reject(new Error(detail))
        }
      },
      fail() {
        reject(new Error('网络连接失败，请检查网络'))
      },
    })
  })
}

/**
 * 微信登录
 */
function wxLogin(code, nickname) {
  return request(config.AUTH_URL + '/wx-login', {
    method: 'POST',
    data: { code, nickname },
  })
}

/**
 * 发送语音消息（上传文件）— 兼容旧版一次性接口
 */
function sendVoice(filePath) {
  return new Promise((resolve, reject) => {
    const token = wx.getStorageSync('token')
    wx.uploadFile({
      url: config.CHAT_URL + '/voice',
      filePath,
      name: 'audio',
      timeout: 60000,
      header: {
        Authorization: 'Bearer ' + token,
      },
      success(res) {
        if (res.statusCode === 200) {
          resolve(JSON.parse(res.data))
        } else if (res.statusCode === 401) {
          wx.removeStorageSync('token')
          wx.redirectTo({ url: '/pages/login/login' })
          reject(new Error('登录已过期'))
        } else {
          try {
            const data = JSON.parse(res.data)
            reject(new Error(data.detail || '发送失败'))
          } catch (e) {
            reject(new Error('发送失败'))
          }
        }
      },
      fail() {
        reject(new Error('上传失败，请检查网络'))
      },
    })
  })
}

/**
 * 语音识别（仅 ASR，不做 AI 回答）
 */
function voiceRecognize(filePath) {
  return new Promise((resolve, reject) => {
    const token = wx.getStorageSync('token')
    wx.uploadFile({
      url: config.CHAT_URL + '/voice-recognize',
      filePath,
      name: 'audio',
      timeout: 30000,
      header: {
        Authorization: 'Bearer ' + token,
      },
      success(res) {
        if (res.statusCode === 200) {
          resolve(JSON.parse(res.data))
        } else if (res.statusCode === 401) {
          wx.removeStorageSync('token')
          wx.redirectTo({ url: '/pages/login/login' })
          reject(new Error('登录已过期'))
        } else {
          try {
            const data = JSON.parse(res.data)
            reject(new Error(data.detail || '语音识别失败'))
          } catch (e) {
            reject(new Error('语音识别失败'))
          }
        }
      },
      fail() {
        reject(new Error('上传失败，请检查网络'))
      },
    })
  })
}

/**
 * 语音问答（传入识别结果，做 RAG + TTS）
 */
function voiceAnswer(msgId, userText, userAudioDuration) {
  return request(config.CHAT_URL + '/voice-answer', {
    method: 'POST',
    data: {
      msg_id: msgId,
      user_text: userText,
      user_audio_duration: userAudioDuration || 0,
    },
    timeout: 60000,
  })
}

/**
 * 发送文字消息
 */
function sendText(text) {
  return request(config.CHAT_URL + '/text', {
    method: 'POST',
    data: { text },
    timeout: 60000,
  })
}

/**
 * 查询音频合成状态
 */
function getAudioStatus(msgId) {
  return request(config.CHAT_URL + '/audio-status/' + msgId)
}

/**
 * 获取聊天历史
 */
function getHistory(page, size) {
  page = page || 1
  size = size || 20
  return request(config.CHAT_URL + '/history?page=' + page + '&size=' + size)
}

module.exports = { wxLogin, sendVoice, voiceRecognize, voiceAnswer, sendText, getHistory, getAudioStatus }
