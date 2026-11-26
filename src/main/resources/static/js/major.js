// WL Student Hub - major and course management module
        async function loadMajorList() {
            const container = document.getElementById('major_card_list');
            if (!container) return;

            try {
                const res = await fetch('/api/majors/with-courses');
                if (!res.ok) throw new Error('加载失败');

                const majors = await res.json();
            cacheMajorCourses(majors);
                allMajorList = majors;
                window.currentMajors = majors;
                container.innerHTML = '';

                if (majors.length === 0) {
                    container.innerHTML = `
                <div class="text-center text-gray-500 py-6">
                    暂无专业数据
                </div>
            `;
                    return;
                }

                // 使用卡片样式渲染每个专业，并在卡片内异步加载课程列表
                majors.forEach(major => {
                    const card = document.createElement('div');
                    card.className = 'glass-effect rounded-2xl p-5 card-shadow border border-white/50 mb-4 hover:scale-[1.01] transition-transform';

                    card.innerHTML = `
                <div class="flex items-center justify-between mb-4 pb-4 border-b-2 border-gray-200">
                    <div class="flex items-center space-x-4">
                        <div class="bg-gradient-to-r from-teal-400 to-cyan-500 p-3 rounded-xl shadow-lg">
                            <i class="fa fa-graduation-cap text-white text-xl"></i>
                        </div>
                        <div>
                            <h3 class="text-lg font-bold text-gray-800">${major.majorName || '未命名专业'}</h3>
                            <p class="text-sm text-gray-500">代码: ${major.majorCode || '-'} · 共 ${major.courseCount || 0} 门课程</p>
                        </div>
                    </div>
                    <div class="flex items-center space-x-3">
                        <button onclick="openMajorCourses('${major.majorId}')" title="添加课程" class="btn-primary text-white px-6 py-3 rounded-xl font-semibold flex items-center space-x-2 shadow-lg"
                             style="background-color: rgb(21, 183, 166);">
                            <i class="fa fa-plus">添加课程</i>
                        </button>

                        <button onclick="editMajor('${major.majorId}')" title="编辑专业" class="text-teal-600 hover:text-teal-700 w-10 h-10 rounded-lg flex items-center justify-center transition-colors bg-white/0">
                            <i class="fa fa-edit"></i>
                        </button>

                        <button onclick="deleteMajor('${major.majorId}')" title="删除专业" class="text-red-600 hover:text-red-700 w-10 h-10 rounded-lg flex items-center justify-center transition-colors bg-white/0">
                            <i class="fa fa-trash"></i>
                        </button>

                        <div class="text-right bg-gradient-to-r from-teal-50 to-cyan-50 px-4 py-2 rounded-xl border border-teal-200">
                            <div class="text-2xl font-bold text-teal-600">${major.totalCredit || 0}</div>
                            <div class="text-xs text-gray-500">学分总计</div>
                        </div>
                    </div>
                </div>

                <div class="space-y-2">
                    <div class="grid grid-cols-12 text-xs font-semibold text-gray-600 pb-2 mb-2 bg-gradient-to-r from-teal-50 to-cyan-50 -mx-5 px-5 py-2 rounded-lg">
                        <div class="col-span-3 flex items-center"><i class="fa fa-book mr-2 text-teal-500"></i>课程名称</div>
                        <div class="col-span-1 text-center"><i class="fa fa-hashtag mr-2 text-teal-500"></i>课程代码</div>
                        <div class="col-span-1 text-center"><i class="fa fa-star mr-2 text-teal-500"></i>学分</div>
                        <div class="col-span-1 text-center"><i class="fa fa-clock mr-2 text-teal-500"></i>学时</div>
                        <div class="col-span-1 text-center"><i class="fa fa-tags mr-2 text-teal-500"></i>类型</div>
                        <div class="col-span-1 text-center"><i class="fa fa-bookmark mr-2 text-teal-500"></i>性质</div>
                        <div class="col-span-1 text-center"><i class="fa fa-calendar mr-2 text-teal-500"></i>学期</div>
                        <div class="col-span-1 text-center"><i class="fa fa-check-circle mr-2 text-teal-500"></i>状态</div>
                        <div class="col-span-2 text-center">操作</div>
                    </div>

                    <div id="major-courses-${major.majorId}" class="space-y-2 px-2" data-major-id="${major.majorId}">
                        <div class="text-gray-500 py-4">正在加载课程...</div>
                    </div>
                </div>

            `;

                    container.appendChild(card);

                    // 异步加载并填充该专业的课程到卡片内
                    (function populateCourses(majorId) {
                        const listEl = document.getElementById('major-courses-' + majorId);
                        if (!listEl) return;
                        try {
                            const courses = (window.majorCoursesCache || {})[String(majorId)] || [];

                            if (!courses || courses.length === 0) {
                                listEl.innerHTML = '<div class="text-center text-gray-500 py-4">暂无课程</div>';
                                return;
                            }

                            let html = '';
                            courses.forEach(c => {
                                html += `
                                <div class="grid grid-cols-12 items-center text-sm py-3 border-b border-gray-100 rounded-lg px-2">
                                    <div class="col-span-3 text-gray-800 font-medium flex items-center">${c.courseName || '-'}</div>
                                    <div class="col-span-1 text-center text-gray-600">${c.courseCode || '-'}</div>
                                    <div class="col-span-1 text-center text-gray-600">${c.credit || '-'}</div>
                                        <div class="col-span-1 text-center text-gray-600">${(c.hours != null && c.hours !== '') ? c.hours : (c.classHours != null && c.classHours !== '') ? c.classHours : '-'}</div>
                                    <div class="col-span-1 text-center text-gray-600">${getCourseTypeLabel(c.courseType)}</div>
                                    <div class="col-span-1 text-center text-gray-600">${getCourseNatureLabel(c.courseNature)}</div>
                                    <div class="col-span-1 text-center text-gray-600">${getSemesterLabel(c.semester)}</div>
                                    <div class="col-span-1 text-center text-gray-600">${getCourseStatusLabel(c.status)}</div>
                                    <div class="col-span-2 text-center flex justify-center space-x-2">
                                        <button class="bg-transparent text-teal-600 hover:text-teal-700 w-8 h-8 rounded-lg transition-all transform hover:scale-110 flex items-center justify-center"  title="编辑" onclick="openEditCourse('${c.courseId}','${majorId}')">
                                            <i class="fa fa-edit text-lg"></i>
                                        </button>
                                        <button class="bg-transparent text-red-600 hover:text-red-700 w-8 h-8 rounded-lg transition-all transform hover:scale-110 flex items-center justify-center"  title="删除" onclick="deleteCourse('${c.courseId}')">
                                            <i class="fa fa-trash text-lg"></i>
                                        </button>
                                    </div>
                                </div>
                            `;
                            });

                            listEl.innerHTML = html;

                        } catch (e) {
                            console.error(e);
                            listEl.innerHTML = '<div class="text-center text-red-500 py-4">课程加载失败</div>';
                        }
                    })(major.majorId);

                });

            } catch (err) {
                console.error(err);
                container.innerHTML = `
            <div class="text-center text-red-500 py-6">
                专业数据加载失败
            </div>
        `;
            }
        }

        async function loadMajorOptions() {
            // 我们希望同时填充多个下拉：筛选（majorSelect）、添加学生（modalMajor）、编辑学生（editModalMajor）
            const ids = ['majorSelect', 'modalMajor', 'editModalMajor'];
            const selects = ids.map(id => document.getElementById(id)).filter(el => el);
            if (selects.length === 0) return;

            try {
                const res = await fetch('/api/majors/with-courses');
                if (!res.ok) throw new Error('加载专业失败');

                const majors = await res.json();
            cacheMajorCourses(majors);

                // 填充每个下拉，并以 majorName 显示（回退到 id）
                selects.forEach(select => {
                    select.innerHTML = '<option value="">请选择专业</option>';
                    majors.forEach(m => {
                        const option = document.createElement('option');
                        option.value = m.majorId; // 提交值使用 majorId
                        option.textContent = m.majorName || m.majorId; // 显示使用 majorName
                        select.appendChild(option);
                    });
                });

            } catch (e) {
                console.error(e);
                alert('专业列表加载失败');
            }
        }

        // 动态加载班级映射并填充下拉（从后端 /api/classes 获取）
        async function loadClassOptions() {
            const ids = ['modalClass', 'editModalClass'];
            const selects = ids.map(id => document.getElementById(id)).filter(el => el);
            if (selects.length === 0) return;
            // 内置回退映射，避免后端未启动时页面无班级选项
            const defaultMap = {
                class1: '计算机科学与技术1班',
                class2: '计算机科学与技术2班',
                class3: '软件工程1班',
                class4: '软件工程2班',
                class5: '网络安全1班'
            };

            try {
                const res = await fetch('/api/classes');
                let map = null;
                if (res.ok) {
                    map = await res.json();
                } else {
                    console.warn('/api/classes 返回非 2xx，将使用默认映射');
                }

                // use fetched map when available, otherwise default
                window.classMap = map && Object.keys(map).length ? map : defaultMap;

                selects.forEach(select => {
                    select.innerHTML = '<option value="">请选择班级</option>';
                    Object.entries(window.classMap).forEach(([k, v]) => {
                        const opt = document.createElement('option');
                        opt.value = k;
                        opt.textContent = v;
                        select.appendChild(opt);
                    });
                });
            } catch (e) {
                console.error('加载班级失败，使用默认映射', e);
                window.classMap = defaultMap;
                selects.forEach(select => {
                    select.innerHTML = '<option value="">请选择班级</option>';
                    Object.entries(window.classMap).forEach(([k, v]) => {
                        const opt = document.createElement('option');
                        opt.value = k;
                        opt.textContent = v;
                        select.appendChild(opt);
                    });
                });
            }
        }

        // 获取班级标签（使用后端映射或回退映射）
        function getClassLabel(code) {
            if (!code) return '';
            if (window.classMap && window.classMap[code]) return window.classMap[code];
            // 回退短映射
            const fallback = {
                class1: '计算机科学与技术1班',
                class2: '计算机科学与技术2班',
                class3: '软件工程1班',
                class4: '软件工程2班',
                class5: '网络安全1班'
            };
            return fallback[code] || code;
        }

        function openMajorCourses(majorId) {
            console.log('查看专业课程:', majorId);
            window.currentMajorId = majorId;
            // 把 majorId 设置到添加课程表单，方便直接添加
            var majorIdInput = document.getElementById('addCourseMajorId');
            if (majorIdInput) majorIdInput.value = majorId;

            // 加载该专业下的课程并打开 Modal
            loadMajorCourses(majorId);
            openModal('addCourseToMajorModal');
        }

        function getCourseTypeLabel(t) {
            if (t == null) return '';
            const key = String(t).toLowerCase().trim();
            // 选修 red, 必修 teal, 专业课 cyan
            switch (key) {
                case 'required':
                case '必修':
                    return '<span class="grade-tag bg-teal-100 text-teal-700 rounded-md px-2 py-0.5">必修</span>';
                case 'elective':
                case '选修':
                    return '<span class="grade-tag bg-red-100 text-red-700 rounded-md px-2 py-0.5">选修</span>';
                case 'public':
                case 'professional':
                case '专业课':
                    return '<span class="grade-tag bg-cyan-100 text-cyan-700 rounded-md px-2 py-0.5">专业课</span>';
                default:
                    // 回退为原始文本，包一层标签保证样式一致
                    return '<span class="grade-tag bg-gray-100 text-gray-700 rounded-md px-2 py-0.5">' + String(t) + '</span>';
            }
        }

        function getCourseNatureLabel(nature) {
            const key = String(nature || '').toLowerCase().trim();
            if (key === 'required' || key === '必修') {
                return '<span class="grade-tag bg-teal-100 text-teal-700 rounded-md px-2 py-0.5">必修</span>';
            }
            if (key === 'elective' || key === '选修') {
                return '<span class="grade-tag bg-yellow-100 text-yellow-700 rounded-md px-2 py-0.5">选修</span>';
            }
            return '<span class="grade-tag bg-gray-100 text-gray-700 rounded-md px-2 py-0.5">未设置</span>';
        }

        function getSemesterLabel(semester) {
            return semester ? '第' + semester + '学期' : '未设置';
        }

        function getCourseStatusLabel(s) {
            if (s == null) return '';
            const key = String(s).toLowerCase().trim();
            // 状态： active -> 绿色， pending -> 黄色， closed -> 灰色
            switch (key) {
                case 'active':
                case '活跃中':
                    return '<span class="grade-tag bg-green-100 text-green-700 rounded-md px-2 py-0.5">活跃中</span>';
                case 'pending':
                case '待开课':
                    return '<span class="grade-tag bg-yellow-100 text-yellow-700 rounded-md px-2 py-0.5">待开课</span>';
                case 'closed':
                case '已结课':
                    return '<span class="grade-tag bg-gray-100 text-gray-700 rounded-md px-2 py-0.5">已结课</span>';
                default:
                    return '<span class="grade-tag bg-gray-100 text-gray-700 rounded-md px-2 py-0.5">' + String(s) + '</span>';
            }
        }

        async function loadMajorCourses(majorId) {
            const container = document.getElementById('majorCourseList');
            if (!container) return;

            container.innerHTML = '<div class="text-gray-500 py-6">正在加载...</div>';

            try {
                const res = await fetch(`/api/major/${majorId}/courses`);
                if (!res.ok) throw new Error('加载失败');
                const courses = await res.json();

                // 保存当前课程列表，便于打开编辑模态时填充表单
                window.currentCourseList = courses;

                if (!courses || courses.length === 0) {
                    container.innerHTML = '<div class="text-center text-gray-500 py-6">暂无课程</div>';
                    return;
                }

                let html = `
                    <div class="grid grid-cols-12 gap-2 font-semibold text-sm text-gray-600 mb-2">
                        <div class="col-span-3">课程名称</div>
                        <div class="col-span-1">课程代码</div>
                        <div class="col-span-1 text-center">学分</div>
                        <div class="col-span-1 text-center">学时</div>
                        <div class="col-span-1">类型</div>
                        <div class="col-span-1">性质</div>
                        <div class="col-span-1">学期</div>
                        <div class="col-span-1 text-center">状态</div>
                        <div class="col-span-2 text-center">操作</div>
                    </div>
                `;

                courses.forEach(c => {
                    html += `
                    <div class="grid grid-cols-12 items-center py-2 px-3 rounded-lg hover:bg-gray-50">
                        <div class="col-span-3 font-medium text-gray-800">${c.courseName}</div>
                        <div class="col-span-1 text-gray-600">${c.courseCode || ''}</div>
                        <div class="col-span-1 text-center text-gray-600">${c.credit || ''}</div>
                        <div class="col-span-1 text-center text-gray-600">${(c.hours != null && c.hours !== '') ? c.hours : (c.classHours != null && c.classHours !== '') ? c.classHours : '-'}</div>
                        <div class="col-span-1 text-gray-600">${getCourseTypeLabel(c.courseType)}</div>
                        <div class="col-span-1 text-gray-600">${getCourseNatureLabel(c.courseNature)}</div>
                        <div class="col-span-1 text-center text-gray-600">${getSemesterLabel(c.semester)}</div>
                        <div class="col-span-1 text-center text-gray-600">${getCourseStatusLabel(c.status)}</div>
                        <div class="col-span-2 flex justify-center space-x-2">
                            <button class="bg-transparent text-teal-600 hover:text-teal-700 w-8 h-8 rounded-lg transition-all transform hover:scale-110 flex items-center justify-center"  title="编辑" onclick="openEditCourse('${c.courseId}','${majorId || ''}')">
                                <i class="fa fa-edit text-lg"></i>
                            </button>
                            <button class="bg-transparent text-red-600 hover:text-red-700 w-8 h-8 rounded-lg transition-all transform hover:scale-110 flex items-center justify-center"  title="删除" onclick="deleteCourse('${c.courseId}')">
                                <i class="fa fa-trash text-lg"></i>
                            </button>
                        </div>
                    </div>
                `;
                });

                // 添加删除课程函数
                window.deleteCourse = async function (courseId) {
                    if (!confirm('确定要删除该课程吗？')) return;
                    try {
                        const res = await fetch('/api/course/' + courseId, { method: 'DELETE' });
                        if (!res.ok) {
                            alert('删除失败');
                            return;
                        }
                        alert('删除成功');
                        loadMajorCourses(majorId);
                        loadMajorList();
                    } catch (e) {
                        console.error(e);
                        alert('删除失败');
                    }
                }

                container.innerHTML = html;

            } catch (err) {
                console.error(err);
                container.innerHTML = '<div class="text-center text-red-500 py-6">课程加载失败</div>';
            }
        }

        // 全局处理器：确保页面上使用 onclick 的按钮不会报未定义错误
        window.openEditCourse = async function (courseId, majorId) {
            const list = window.currentCourseList || [];
            let course = list.find(c => String(c.courseId) === String(courseId));
            const set = (id, v) => {
                const el = document.getElementById(id);
                if (!el) return;
                if (el.tagName === 'SELECT' || el.type === 'text' || el.type === 'number' || el.tagName === 'TEXTAREA' || el.type === 'hidden') {
                    el.value = v == null ? '' : v;
                }
            };
            if (course) {
                set('editCourseId', course.courseId);
                set('editCourseName', course.courseName || '');
                set('editCourseCode', course.courseCode || '');
                set('editCourseCredit', course.credit || '');
                set('editCourseHours', course.hours || course.classHours || '');
                set('editCourseType', course.courseType || '');
                set('editCourseNature', course.courseNature || '');
                set('editCourseSemester', course.semester || '');
                set('editCourseStatus', course.status || '');
                set('editCourseDescription', course.description || '');
                openModal('editCourseModal');
                return;
            }

            // 如果传入 majorId，先加载该专业的课程再尝试查找
            if (majorId) {
                try {
                    await loadMajorCourses(majorId);
                    course = (window.currentCourseList || []).find(c => String(c.courseId) === String(courseId));
                    if (course) {
                        set('editCourseId', course.courseId);
                        set('editCourseName', course.courseName || '');
                        set('editCourseCode', course.courseCode || '');
                        set('editCourseCredit', course.credit || '');
                        set('editCourseHours', course.hours || course.classHours || '');
                        set('editCourseType', course.courseType || '');
                        set('editCourseNature', course.courseNature || '');
                        set('editCourseSemester', course.semester || '');
                        set('editCourseStatus', course.status || '');
                        set('editCourseDescription', course.description || '');
                        openModal('editCourseModal');
                        return;
                    }
                } catch (e) {
                    console.error('加载专业课程失败', e);
                }
            }

            alert('无法加载课程信息（后端不支持直接查询或未找到）');
        };
        

        window.deleteCourse = async function (courseId) {
            if (!confirm('确定要删除该课程吗？')) return;
            try {
                const res = await fetch('/api/course/' + courseId, { method: 'DELETE' });
                if (!res.ok) {
                    alert('删除失败');
                    return;
                }
                alert('删除成功');
                if (window.currentMajorId && typeof loadMajorCourses === 'function') loadMajorCourses(window.currentMajorId);
                if (typeof loadMajorList === 'function') loadMajorList();
            } catch (e) {
                console.error(e);
                alert('删除失败');
            }
        };

        function editMajor(majorId) {
            const major = allMajorList.find(m => m.majorId === majorId);
            if (!major) {
                alert('未找到该专业');
                return;
            }


            // 打开编辑课程模态并填充表单
            window.openEditCourse = function (courseId) {
                const list = window.currentCourseList || [];
                const course = list.find(c => c.courseId === courseId);
                if (!course) {
                    alert('未找到课程数据');
                    return;
                }

                const set = (id, v) => {
                    const el = document.getElementById(id);
                    if (!el) return;
                    if (el.tagName === 'SELECT' || el.type === 'text' || el.type === 'number' || el.tagName === 'TEXTAREA' || el.type === 'hidden') {
                        el.value = v == null ? '' : v;
                    }
                };

                set('editCourseId', course.courseId);
                set('editCourseName', course.courseName);
                set('editCourseCode', course.courseCode);
                set('editCourseCredit', course.credit);
                set('editCourseHours', course.hours || course.classHours || '');
                set('editCourseType', course.courseType);
                set('editCourseNature', course.courseNature);
                set('editCourseSemester', course.semester);
                set('editCourseStatus', course.status);
                set('editCourseDescription', course.description || '');

                openModal('editCourseModal');
            }
            document.getElementById('editMajorId').value = major.majorId;
            document.getElementById('editMajorName').value = major.majorName;
            document.getElementById('editMajorCode').value = major.majorCode;
            document.getElementById('editMajorDescription').value = major.description || '';

            openModal('editMajorModal');
        }


        async function deleteMajor(majorId) {
            if (!confirm('确定删除该专业吗？')) return;

            await fetch(`/api/major/${majorId}`, { method: 'DELETE' });
            loadMajorList();
        }

        function closeEditMajorModal() {
            const modal = document.getElementById('editMajorModal');
            if (!modal) return;

            modal.classList.add('hidden');
            document.body.classList.remove('overflow-hidden');
        }

        // Modal 控制函数
        function openModal(modalId) {
            document.getElementById(modalId).classList.remove('hidden');
        }

        function closeModal(modalId) {
            document.getElementById(modalId).classList.add('hidden');
        }

        // 初始化 Modal 事件
        document.addEventListener('DOMContentLoaded', function () {


            // ===== 添加专业 Modal =====
            var addMajorBtn = document.getElementById('addMajorBtn');
            if (addMajorBtn) {
                addMajorBtn.addEventListener('click', function () {
                    openModal('addMajorModal');
                });
            }

            var closeAddMajorModal = document.getElementById('closeAddMajorModal');
            if (closeAddMajorModal) {
                closeAddMajorModal.addEventListener('click', function () {
                    closeModal('addMajorModal');
                });
            }

            var cancelAddMajor = document.getElementById('cancelAddMajor');
            if (cancelAddMajor) {
                cancelAddMajor.addEventListener('click', function () {
                    closeModal('addMajorModal');
                });
            }

            var addMajorModal = document.getElementById('addMajorModal');
            if (addMajorModal) {
                addMajorModal.addEventListener('click', function (e) {
                    if (e.target === this) {
                        closeModal('addMajorModal');
                    }
                });
            }

            // 修改分数 Modal
            document.getElementById('closeEditScoreModal').addEventListener('click', function () {
                closeModal('editScoreModal');
            });
            document.getElementById('cancelEditScore').addEventListener('click', function () {
                closeModal('editScoreModal');
            });

            // 添加学生 Modal
            document.getElementById('addStudentBtn').addEventListener('click', function () {
                openModal('addStudentModal');
            });
            document.getElementById('closeAddStudentModal').addEventListener('click', function () {
                closeModal('addStudentModal');
            });
            document.getElementById('cancelAddStudent').addEventListener('click', function () {
                closeModal('addStudentModal');
            });

            // 编辑学生 Modal
            document.getElementById('closeEditStudentModal').addEventListener('click', function () {
                closeModal('editStudentModal');
            });
            document.getElementById('cancelEditStudent').addEventListener('click', function () {
                closeModal('editStudentModal');
            });

            // 添加成绩 Modal
            document.getElementById('addGradeBtn').addEventListener('click', function () {
                openModal('addGradeModal');
            });
            document.getElementById('closeAddGradeModal').addEventListener('click', function () {
                closeModal('addGradeModal');
            });
            document.getElementById('cancelAddGrade').addEventListener('click', function () {
                closeModal('addGradeModal');
            });

            // 添加课程 Modal
            var addCourseBtn = document.getElementById('addCourseBtn');
            if (addCourseBtn) {
                addCourseBtn.addEventListener('click', function () {
                    openModal('addCourseModal');
                });
            }
            var closeAddCourseModal = document.getElementById('closeAddCourseModal');
            if (closeAddCourseModal) {
                closeAddCourseModal.addEventListener('click', function () {
                    closeModal('addCourseModal');
                });
            }
            var cancelAddCourse = document.getElementById('cancelAddCourse');
            if (cancelAddCourse) {
                cancelAddCourse.addEventListener('click', function () {
                    closeModal('addCourseModal');
                });
            }

            // 点击 Modal 背景关闭
            document.getElementById('editScoreModal').addEventListener('click', function (e) {
                if (e.target === this) {
                    closeModal('editScoreModal');
                }
            });
            document.getElementById('addStudentModal').addEventListener('click', function (e) {
                if (e.target === this) {
                    closeModal('addStudentModal');
                }
            });
            document.getElementById('editStudentModal').addEventListener('click', function (e) {
                if (e.target === this) {
                    closeModal('editStudentModal');
                }
            });
            document.getElementById('addGradeModal').addEventListener('click', function (e) {
                if (e.target === this) {
                    closeModal('addGradeModal');
                }
            });
            var addCourseModal = document.getElementById('addCourseModal');
            if (addCourseModal) {
                addCourseModal.addEventListener('click', function (e) {
                    if (e.target === this) {
                        closeModal('addCourseModal');
                    }
                });
            }

            // 编辑课程 Modal
            var closeEditCourseModal = document.getElementById('closeEditCourseModal');
            if (closeEditCourseModal) {
                closeEditCourseModal.addEventListener('click', function () {
                    closeModal('editCourseModal');
                });
            }
            var cancelEditCourse = document.getElementById('cancelEditCourse');
            if (cancelEditCourse) {
                cancelEditCourse.addEventListener('click', function () {
                    closeModal('editCourseModal');
                });
            }
            var editCourseModal = document.getElementById('editCourseModal');
            if (editCourseModal) {
                editCourseModal.addEventListener('click', function (e) {
                    if (e.target === this) {
                        closeModal('editCourseModal');
                    }
                });
            }

            // 添加专业
            var addMajorForm = document.getElementById('addMajorForm');
            if (addMajorForm) {
                addMajorForm.addEventListener('submit', async function (e) {
                    e.preventDefault(); // ❗非常关键，阻止表单默认提交

                    const majorId = document.getElementById('addMajorName').value.trim();
                    const majorCode = document.getElementById('addMajorCode').value.trim();
                    const description = document.getElementById('addMajorDescription').value.trim();

                    if (!majorId || !majorCode) {
                        alert('专业名称和专业代码不能为空');
                        return;
                    }

                    try {
                        const res = await fetch('/api/major', {
                            method: 'POST',
                            headers: {
                                'Content-Type': 'application/json'
                            },
                            body: JSON.stringify({
                                majorId,
                                majorCode,
                                description
                            })
                        });

                        const data = await res.json();

                        if (!res.ok) {
                            alert(data.message || '添加专业失败');
                            return;
                        }

                        alert('专业添加成功');

                        closeModal('addMajorModal');
                        addMajorForm.reset();

                        // 🔥 如果你有专业列表 / 下拉框
                        if (typeof loadMajorList === 'function') {
                            loadMajorList();
                        }

                    } catch (err) {
                        console.error('添加专业失败', err);
                        alert('请求失败，请检查后端');
                    }
                });
            }


            // 添加课程到专业 Modal
            var closeAddCourseToMajorModal = document.getElementById('closeAddCourseToMajorModal');
            if (closeAddCourseToMajorModal) {
                closeAddCourseToMajorModal.addEventListener('click', function () {
                    closeModal('addCourseToMajorModal');
                });
            }
            var cancelAddCourseToMajor = document.getElementById('cancelAddCourseToMajor');
            if (cancelAddCourseToMajor) {
                cancelAddCourseToMajor.addEventListener('click', function () {
                    closeModal('addCourseToMajorModal');
                });
            }
            var addCourseToMajorModal = document.getElementById('addCourseToMajorModal');
            if (addCourseToMajorModal) {
                addCourseToMajorModal.addEventListener('click', function (e) {
                    if (e.target === this) {
                        closeModal('addCourseToMajorModal');
                    }
                });
            }

            loadMajorList();
            loadMajorOptions();
            loadClassOptions();
        });
        var editMajorForm = document.getElementById('editMajorForm');
        if (editMajorForm) {
            editMajorForm.addEventListener('submit', async function (e) {
                e.preventDefault();

                const body = {
                    majorId: document.getElementById('editMajorName').value.trim(),
                    majorCode: document.getElementById('editMajorCode').value.trim(),
                    description: document.getElementById('editMajorDescription').value.trim()
                };

                const majorId = document.getElementById('editMajorId').value;

                const res = await fetch(`/api/major/${majorId}`, {
                    method: 'PUT',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify(body)
                });

                if (!res.ok) {
                    alert('专业修改失败');
                    return;
                }

                alert('专业修改成功');
                closeModal('editMajorModal');
                loadMajorList();
            });
        }

        // 编辑专业 Modal：点击背景关闭
        var editMajorModal = document.getElementById('editMajorModal');
        if (editMajorModal) {
            editMajorModal.addEventListener('click', function (e) {
                if (e.target === this) {
                    closeModal('editMajorModal');
                }
            });
        }

        var addCourseToMajorForm = document.getElementById('addCourseToMajorForm');
        if (addCourseToMajorForm) {
            addCourseToMajorForm.addEventListener('submit', async function (e) {
                e.preventDefault();
                var formData = new FormData(this);
                var bodyData = Object.fromEntries(formData.entries());

                try {
                    const res = await fetch('/api/course', {
                        method: 'POST',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify(bodyData)
                    });

                    if (!res.ok) {
                        const err = await res.json().catch(() => null);
                        alert('课程添加失败: ' + (err?.message || res.statusText));
                        return;
                    }

                    alert('课程添加成功！');
                    document.getElementById('addCourseToMajorForm').reset();
                    // 重新加载课程列表和专业列表统计
                    loadMajorCourses(bodyData.majorId);
                    loadMajorList();

                } catch (err) {
                    console.error(err);
                    alert('课程添加失败');
                }
            });
        }

        var editCourseForm = document.getElementById('editCourseForm');
        if (editCourseForm) {
            editCourseForm.addEventListener('submit', async function (e) {
                e.preventDefault();
                const formData = new FormData(this);
                const bodyData = Object.fromEntries(formData.entries());
                bodyData.credit = Number(bodyData.credit);
                bodyData.hours = Number(bodyData.hours);
                bodyData.semester = Number(bodyData.semester);

                try {
                    const res = await fetch('/api/course/' + bodyData.courseId, {
                        method: 'PUT',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify(bodyData)
                    });
                    const data = await res.json().catch(() => ({}));
                    if (!res.ok) {
                        alert(data.message || '课程修改失败');
                        return;
                    }
                    alert('课程修改成功');
                    closeModal('editCourseModal');
                    if (window.currentMajorId) loadMajorCourses(window.currentMajorId);
                    loadMajorList();
                } catch (err) {
                    console.error('课程修改失败', err);
                    alert('课程修改失败，请检查后端服务');
                }
            });
        }

function cacheMajorCourses(majors) {
    window.majorCoursesCache = {};
    (majors || []).forEach(m => {
        window.majorCoursesCache[String(m.majorId)] = m.courses || [];
    });
}
