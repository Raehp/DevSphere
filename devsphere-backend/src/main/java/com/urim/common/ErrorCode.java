package com.urim.common;

import lombok.Getter;

@Getter
public enum ErrorCode {

    SUCCESS(200, "success"),
    PARAM_ERROR(400, "请求参数错误"),
    NOT_FOUND(404, "资源不存在"),
    USERNAME_EXISTS(40901, "用户名已被占用"),
    EMAIL_EXISTS(40902, "邮箱已被注册"),
    BUSINESS_ERROR(40000, "业务处理失败"),
    SYSTEM_ERROR(500, "服务器内部异常");

    private final int code;
    private final String message;

    ErrorCode(int code, String message) {
        this.code = code;
        this.message = message;
    }
}
