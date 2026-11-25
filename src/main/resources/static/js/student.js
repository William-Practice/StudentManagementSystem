// WL Student Hub - student management module
        // 加载学生列表
        function loadStudentList() {
            fetch('./api/student')
                .then(response => {
                    if (!response.ok) {
                        throw new Error('网络响应异常: ' + response.status);
                    }
                    return response.json();
                })
                .then(students => {
                    renderStudentList(students);
                })
                .catch(error => {
                    console.error('加载学生列表时发生错误:', error);
                    document.getElementById('studentListContent').innerHTML =
                        '<div class="text-center py-8 text-red-500">加载学生数据失败: ' + error.message + '</div>';
                });
        }

        function renderStudentList(students) {
            const container = document.getElementById('studentListContent');

            if (!students || students.length === 0) {
                container.innerHTML =
                    '<div class="text-center py-8 text-gray-500">暂无学生数据</div>';
                return;
            }

            let html = '';
            const genderMap = { male: '男', female: '女', M: '男', F: '女' };
            students.forEach(student => {
                console.log(student);
                const genderText = genderMap[student.gender] || student.gender || '未填写';
                html += `
            <div class="grid grid-cols-12 items-center py-3 px-4 hover:bg-teal-50 rounded-xl transition-all group">
                <div class="col-span-2 font-medium text-gray-800">${student.studentId || ''}</div>
                <div class="col-span-2 font-medium text-gray-800">${student.name || ''}</div>
                <div class="col-span-1 text-center">${genderText}</div>
                <div class="col-span-1 text-center">${student.age || ''}</div>

                <!-- ✅ 这里是关键 -->
                <div class="col-span-2 text-gray-600">${student.major || ''}</div>

                <div class="col-span-2 text-gray-600">${(typeof getClassLabel === 'function') ? getClassLabel(student.className) : (student.className || '')}</div>

                <div class="col-span-2 flex justify-center space-x-2">
                    <button onclick="editStudent('${student.studentId}')"
                        class="px-3 py-1 bg-teal-100 text-teal-600 rounded-lg hover:bg-teal-200 transition-all text-sm">
                        编辑
                    </button>
                    <button onclick="deleteStudent('${student.studentId}')"
                        class="px-3 py-1 bg-red-100 text-red-600 rounded-lg hover:bg-red-200 transition-all text-sm">
                        删除
                    </button>
                </div>
            </div>
        `;
            });

            container.innerHTML = html;
        }


        // 加载成绩数据
        function searchStudents() {
            const keyword = document.getElementById('searchStudentInput').value.trim().toLowerCase();
            if (!keyword) {
                loadStudentList(); // 如果没有关键字，则加载全部学生
                return;
            }

            fetch('./api/student')
                .then(response => response.json())
                .then(students => {
                    // 根据关键字过滤学生
                    const filteredStudents = students.filter(student =>
                        (student.name && student.name.toLowerCase().includes(keyword)) ||
                        (student.studentId && student.studentId.toLowerCase().includes(keyword))
                    );
                    renderStudentList(filteredStudents);
                })
                .catch(error => {
                    console.error('查询学生时发生错误:', error);
                    document.getElementById('studentListContent').innerHTML =
                        '<div class="text-center py-8 text-red-500">查询失败: ' + error.message + '</div>';
                });
        }

        // 重置学生搜索
        function resetStudentSearch() {
            document.getElementById('searchStudentInput').value = '';
            loadStudentList();
        }

        async function editStudent(studentId) {
            try {
                const res = await fetch(`/api/student/${studentId}`);
                if (!res.ok) {
                    alert('获取学生信息失败');
                    return;
                }

                const s = await res.json();

                // 隐藏 ID（提交用）
                document.getElementById('editStudentId').value = s.studentId;

                // 展示 ID
                document.getElementById('editModalStudentId').value = s.studentId;

                document.getElementById('editModalStudentName').value = s.name;
                document.getElementById('editModalAge').value = s.age;
                document.getElementById('editModalMajor').value = s.majorName || s.major || s.majorId || '';
                document.getElementById('editModalClass').value = s.className;
                document.getElementById('editModalEnrollmentYear').value = s.enrollmentYear;
                document.getElementById('editModalEducationSystem').value = s.educationSystem;
                document.getElementById('editModalEmail').value = s.email;
                document.getElementById('editModalPhone').value = s.phone;
                document.getElementById('editModalBirthDate').value = s.birthDate?.substring(0, 10);
                document.getElementById('editModalEthnicity').value = s.ethnicity;

                // 性别 radio
                document
                    .querySelector(`input[name="editGender"][value="${s.gender}"]`)
                    ?.click();

                openModal('editStudentModal');

            } catch (e) {
                console.error(e);
                alert('请求失败');
            }
        }


        // 删除分数
        function deleteStudent(studentId) {
            if (!confirm('确定要删除该学生吗？')) {
                return;
            }

            console.log('准备删除学生:', studentId);

            fetch(`/api/student/${studentId}`, {
                method: 'DELETE'
            })
                .then(response => {
                    if (!response.ok) {
                        throw new Error('删除失败');
                    }
                    return response.json();
                })
                .then(data => {
                    alert(data.message || '学生删除成功');
                    loadStudentList(); // 重新加载学生列表
                })
                .catch(error => {
                    console.error('删除学生失败:', error);
                    alert('删除失败');
                });
        }

        document.getElementById('editStudentForm')
            .addEventListener('submit', async function (e) {

                e.preventDefault(); // ⭐ 阻止页面刷新

                const studentId = document.getElementById('editStudentId').value;

                const student = {
                    name: document.getElementById('editModalStudentName').value,
                    gender: document.querySelector('input[name="editGender"]:checked')?.value,
                    age: Number(document.getElementById('editModalAge').value),
                    major: document.getElementById('editModalMajor').value,
                    className: document.getElementById('editModalClass').value,
                    enrollmentYear: document.getElementById('editModalEnrollmentYear').value,
                    educationSystem: document.getElementById('editModalEducationSystem').value,
                    email: document.getElementById('editModalEmail').value,
                    phone: document.getElementById('editModalPhone').value,
                    birthDate: document.getElementById('editModalBirthDate').value,
                    ethnicity: document.getElementById('editModalEthnicity').value
                };

                try {
                    const res = await fetch(`/api/student/${studentId}`, {
                        method: 'PUT',
                        headers: { 'Content-Type': 'application/json' },
                        body: JSON.stringify(student)
                    });

                    const data = await res.json();

                    if (!res.ok) {
                        alert(data.message || '修改失败');
                        return;
                    }

                    alert('学生信息修改成功');
                    closeModal('editStudentModal');
                    loadStudentList();

                } catch (err) {
                    console.error(err);
                    alert('请求失败');
                }
            });


        async function submitEditStudent() {
            const studentId = document.getElementById('editStudentId').value;

            const student = {
                name: document.getElementById('editStudentName').value,
                gender: document.getElementById('editGender').value,
                age: Number(document.getElementById('editAge').value),
                major: document.getElementById('editMajor').value,
                className: document.getElementById('editClass').value
            };

            try {
                const res = await fetch(`/api/student/${studentId}`, {
                    method: 'PUT',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify(student)
                });

                const data = await res.json();

                if (!res.ok) {
                    alert(data.message || '修改失败');
                    return;
                }

                alert('学生信息修改成功');
                closeModal('editStudentModal');
                loadStudentList();
            } catch (e) {
                console.error(e);
                alert('请求失败');
            }
        }
        // 当页面加载完成后自动加载学生列表
        document.addEventListener('DOMContentLoaded', function () {
            // 显示学生管理模块时加载数据
            const studentNav = document.querySelector('a[href="#students"]');
            if (studentNav) {
                studentNav.addEventListener('click', function (e) {
                    setTimeout(loadStudentList, 100); // 稍微延迟以确保DOM更新完成
                });
            }

            // 如果当前已经在学生管理模块，则直接加载数据
            if (document.getElementById('students-section') &&
                !document.getElementById('students-section').classList.contains('hidden')) {
                loadStudentList();
            }

            // 新增：默认加载学生列表，确保页面初始化时就显示数据
            loadStudentList();
        });


        // 当页面加载完成后自动加载学生列表
        document.addEventListener('DOMContentLoaded', function () {
            // 显示学生管理模块时加载数据
            const studentNav = document.querySelector('a[href="#students"]');
            if (studentNav) {
                studentNav.addEventListener('click', function (e) {
                    setTimeout(loadStudentList, 100); // 稍微延迟以确保DOM更新完成
                });
            }

            // 如果当前已经在学生管理模块，则直接加载数据
            if (document.getElementById('students-section') &&
                !document.getElementById('students-section').classList.contains('hidden')) {
                loadStudentList();
            }

            // 页面加载完成后默认显示学生管理模块并加载数据
            setTimeout(function () {
                // 默认显示学生管理模块
                if (typeof showSection === 'function') {
                    showSection('students');
                }
                // 加载学生数据
                loadStudentList();
            }, 500);
        });

        // 修改添加学生表单提交逻辑
        document.getElementById('addStudentForm').addEventListener('submit', function (e) {
            e.preventDefault();

            // 手动获取表单数据而不是使用FormData
            var bodyData = {
                studentId: document.getElementById('modalStudentId').value,
                name: document.getElementById('modalStudentName').value,
                gender: document.querySelector('input[name="gender"]:checked')?.value || '',
                age: parseInt(document.getElementById('modalAge').value) || 0,
                majorId: document.getElementById('modalMajor').value,
                className: document.getElementById('modalClass').value,
                enrollmentYear: document.getElementById('modalEnrollmentYear').value,
                educationSystem: document.getElementById('modalEducationSystem').value,
                email: document.getElementById('modalEmail').value,
                phone: document.getElementById('modalPhone').value,
                birthDate: document.getElementById('modalBirthDate').value ?
                    new Date(document.getElementById('modalBirthDate').value) : null,
                ethnicity: document.getElementById('modalEthnicity').value,
                schoolId: "10361", // 默认学校ID，可以根据需要调整
                score: null // 初始分数为空
            };

            console.log('准备发送的学生数据:', bodyData);

            fetch('./api/student', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json;charset=UTF-8',
                },
                body: JSON.stringify(bodyData)
            })
                .then(response => {
                    console.log('服务器响应状态:', response.status);
                    if (!response.ok) {
                        throw new Error('网络响应异常: ' + response.status);
                    }
                    return response.json();
                })
                .then(data => {
                    console.log('服务器响应数据:', data);
                    if (data.message && data.message.includes('成功')) {
                        alert('学生添加成功！');
                        closeModal('addStudentModal');
                        document.getElementById('addStudentForm').reset();
                        // 重新加载学生列表
                        loadStudentList();
                    } else {
                        alert('学生添加失败：' + (data.message || '未知错误'));
                    }
                })
                .catch(error => {
                    console.error('添加学生时发生错误:', error);
                    alert('学生添加失败：' + error.message);
                });
        });
