package com.urim.user.controller;

import com.urim.common.ErrorCode;
import com.urim.common.Result;
import com.urim.user.entity.SysUser;
import com.urim.user.mapper.SysUserMapper;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/v1/users")
public class UserController {

    private final SysUserMapper userMapper;

    public UserController(SysUserMapper userMapper) {
        this.userMapper = userMapper;
    }

    @GetMapping
    public Result<List<SysUser>> list() {
        return Result.success(userMapper.selectList(null));
    }

    @GetMapping("/{id}")
    public Result<SysUser> getById(@PathVariable Long id) {
        SysUser user = userMapper.selectById(id);

        if (user == null) {
            return Result.error(ErrorCode.NOT_FOUND);
        }

        return Result.success(user);
    }
}
