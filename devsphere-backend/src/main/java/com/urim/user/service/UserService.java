package com.urim.user.service;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.urim.common.BusinessException;
import com.urim.common.ErrorCode;
import com.urim.user.dto.RegisterRequest;
import com.urim.user.entity.SysUser;
import com.urim.user.mapper.SysUserMapper;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;

@Service
public class UserService {

    private final SysUserMapper userMapper;
    private final PasswordEncoder passwordEncoder;

    public UserService(SysUserMapper userMapper, PasswordEncoder passwordEncoder) {
        this.userMapper = userMapper;
        this.passwordEncoder = passwordEncoder;
    }

    public Long register(RegisterRequest request) {
        boolean nameTaken = userMapper.exists(
                Wrappers.<SysUser>lambdaQuery()
                        .eq(SysUser::getUsername, request.username()));
        if (nameTaken) {
            throw new BusinessException(ErrorCode.USERNAME_EXISTS);
        }

        SysUser user = new SysUser();
        user.setUsername(request.username());
        user.setPassword(passwordEncoder.encode(request.password()));
        user.setNickname(request.nickname());
        user.setEmail(request.email());
        user.setStatus(1);

        try {
            userMapper.insert(user);
        } catch (DuplicateKeyException e) {
            throw new BusinessException(ErrorCode.EMAIL_EXISTS);
        }
        return user.getId();
    }
}
