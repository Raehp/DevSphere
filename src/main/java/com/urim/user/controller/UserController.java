package com.urim.user.controller;

import com.urim.common.Result;
import com.urim.user.entity.SysUser;
import com.urim.user.mapper.SysUserMapper;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/users")
public class UserController {

    private final SysUserMapper userMapper;

    public UserController(SysUserMapper userMapper) {
        this.userMapper = userMapper;
    }

    @GetMapping
    public Result<List<SysUser>> list() {
        List<SysUser> users = userMapper.selectList(null);

        // 不向接口返回密码哈希
        users.forEach(user -> user.setPassword(null));

        return Result.success(users);
    }

    @GetMapping("/{id}")
    public Result<SysUser> getById(@PathVariable Long id) {
        SysUser user = userMapper.selectById(id);

        if (user == null) {
            return Result.error("用户不存在");
        }

        user.setPassword(null);
        return Result.success(user);
    }
}

