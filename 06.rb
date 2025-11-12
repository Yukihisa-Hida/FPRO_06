Pos = Struct.new(:x, :y)
Vec = Struct.new(:x, :y)
Col = Struct.new(:r, :g, :b, :a)
BlendMode = Struct.new(:mode)
Layer = Struct.new(:arr, :blend_mode)

NORMAL = BlendMode.new(0)
LIGHTER = BlendMode.new(1)

W = 700
H = 400

CANVAS = []

CANVAS[0] = Layer.new(Array.new(H) do
    Array.new(W) do
        Col.new(0,0,0,1)
    end
end,
NORMAL)

for i in 1..10 do
    CANVAS[i] = Layer.new(Array.new(H) do
        Array.new(W) do
            Col.new(0,0,0,0)
        end
    end,
    NORMAL)
end


def getAverageColor(cols)
    r, g, b, a = 0, 0, 0, 0
    cols.each do |c|
        r += c.r
        g += c.g
        b += c.b
        a += c.a
    end
    return Col.new(r / cols.length, g / cols.length, b / cols.length, a / cols.length)
end

def cross(v1, v2)
    return v1.x * v2.y - v1.y * v2.x
end

def pset(l, pos, c)
    CANVAS[l].arr[pos.y][pos.x] = c
end

def strokeLine(l, pos1, pos2, lw, aa, c)
    if pos1.x == pos2.x
        for y in [pos1.y, pos2.y].min...[pos1.y, pos2.y].max do
            lw.times do |w|
                pc = blend(CANVAS[l].arr[y][pos1.x + w], Col.new(c.r, c.g, c.b, c.a), NORMAL)
                pset(l, Pos.new(pos1.x + w, y), pc)
            end
        end
    elsif pos1.y == pos2.y
        for x in [pos1.x, pos2.x].min...[pos1.x, pos2.x].max do
            lw.times do |w|
                pc = blend(CANVAS[l].arr[pos1.y + w][x], Col.new(c.r, c.g, c.b, c.a), NORMAL)
                pset(l, Pos.new(x, pos1.y + w), pc)
            end
        end
    else
        la = 1.0 * (pos2.y - pos1.y) / (pos2.x - pos1.x)
        lb = pos1.y - la * pos1.x
        dx = la < 1 ? 0 : 1
        dy = la < 1 ? 1 : 0
        for y in ([pos1.y, pos2.y].min - lw/2 * dy)...([pos1.y, pos2.y].max + lw/2 * dy) do
            for x in ([pos1.x, pos2.x].min - lw/2 * dx)...([pos1.x, pos2.x].max + lw/2 * dx) do
                count = 0
                for i in -aa..aa do
                    for j in -aa..aa do
                        m = aa * 2 + 1
                        sx = x + 1.0 / m * i
                        sy = y + 1.0 / m * j
                        y1 = sy - dy * 1.0 * lw / 2
                        y2 = sy + dy * 1.0 * lw / 2
                        x1 = sx - dx * 1.0 * lw / 2
                        x2 = sx + dx * 1.0 * lw / 2
                        py = la * x + lb
                        px = (y - lb) / la
                        if (y1 <= py && py <= y2) || (x1 <= px && px <= x2)
                            count += 1
                        end
                    end
                end
                a = 1.0 * c.a * count / (aa * 2 + 1)**2
                pc = blend(CANVAS[l].arr[y][x], Col.new(c.r, c.g, c.b, a), NORMAL)
                pset(l, Pos.new(x, y), pc)
                #     end
                # end
            end
        end
    end
end

def fillCircle(l, pos, r, aa, c)
    (r * 2 + 1).times do |dy|
        (r * 2 + 1).times do |dx|
            px = pos.x - r + dx
            py = pos.y - r + dy
            if px < 0 || W <= px || py < 0 || H <= py
                next
            end
            if (pos.x - px) ** 2 + (pos.y - py) ** 2 <= (r - 1) ** 2
                pc = blend(CANVAS[l].arr[py][px], Col.new(c.r, c.g, c.b, c.a), NORMAL)
                pset(l, Pos.new(px, py), pc)
            elsif (pos.x - px) ** 2 + (pos.y - py) ** 2 <= (r + 1) ** 2
                count = 0
                for i in -aa..aa do
                    for j in -aa..aa do
                        sx = pos.x - px + 1.0 / (aa * 2 + 1) * i
                        sy = pos.y - py + 1.0 / (aa * 2 + 1) * j
                        if sx ** 2 + sy ** 2 <= r ** 2
                            count += 1
                        end
                    end
                end
                a = 1.0 * c.a * count / (aa * 2 + 1)**2
                pc = blend(CANVAS[l].arr[py][px], Col.new(c.r, c.g, c.b, a), NORMAL)
                pset(l, Pos.new(px, py), pc)
            end
        end
    end
end


def fillTriangle(l, pos1, pos2, pos3, c)
    vecAB = Vec.new(pos2.x - pos1.x, pos2.y - pos1.y)
    vecBC = Vec.new(pos3.x - pos2.x, pos3.y - pos2.y)
    vecCA = Vec.new(pos1.x - pos3.x, pos1.y - pos3.y)
    xmin = [pos1.x, pos2.x, pos3.x].min
    xmax = [pos1.x, pos2.x, pos3.x].max
    ymin = [pos1.y, pos2.y, pos3.y].min
    ymax = [pos1.y, pos2.y, pos3.y].max
    for y in ymin...ymax do
        for x in xmin...xmax do
            vecAP = Vec.new(x - pos1.x, y - pos1.y)
            vecBP = Vec.new(x - pos2.x, y - pos2.y)
            vecCP = Vec.new(x - pos3.x, y - pos3.y)
            c1 = cross(vecAB, vecBP)
            c2 = cross(vecBC, vecCP)
            c3 = cross(vecCA, vecAP)

            if (c1 > 0 && c2 > 0 && c3 > 0) || (c1 < 0 && c2 < 0 && c3 < 0)
                pc = blend(CANVAS[l].arr[y][x], Col.new(c.r, c.g, c.b, c.a), NORMAL)
                pset(l, Pos.new(x, y), pc)
            end
        end
    end
end

def blend(c1, c2, mode)
    if c2.a == 0
        return c1
    end
    case mode
    when NORMAL then
        a = c1.a * (1 - c2.a) + c2.a
        r = c1.a * (1 - c2.a) * c1.r + c2.a * c2.r
        g = c1.a * (1 - c2.a) * c1.g + c2.a * c2.g
        b = c1.a * (1 - c2.a) * c1.b + c2.a * c2.b
        return Col.new(r, g, b, a)
    when LIGHTER then
        a = c1.a + c2.a - c1.a * c2.a
        r = (c1.a * [255, c1.r + c2.a / a * c2.r].min + (1 - c1.a) * c2.a * c2.r) / a
        g = (c1.a * [255, c1.g + c2.a / a * c2.g].min + (1 - c1.a) * c2.a * c2.g) / a
        b = (c1.a * [255, c1.b + c2.a / a * c2.b].min + (1 - c1.a) * c2.a * c2.b) / a
        return Col.new(r, g, b, a)
    end
end


$img = Array.new(H) do
    Array.new(W) do
        Col.new(0,0,0,1)
    end
end

def blendImage()
    CANVAS.each do |layer|
        H.times do |y|
            W.times do |x|
                $img[y][x] = blend($img[y][x], layer.arr[y][x], layer.blend_mode)
            end
        end
    end
end

def gauss(x, y, sigma)
    return Math::E ** (-(x**2 + y**2) / (2 * sigma**2))
    # / (2 * Math::PI * sigma**2)
end

def blur(l, sigma)
    if sigma == 0
        return
    end
    kernel = []
    for dy in -sigma..sigma do
        kernel[dy + sigma] = []
        for dx in -sigma..sigma do
            kernel[dy + sigma][dx + sigma] = gauss(dx, dy, sigma)
        end
    end
    s = kernel.flatten.sum
    for dy in -sigma..sigma do
        for dx in -sigma..sigma do
            kernel[dy + sigma][dx + sigma] /= s
        end
    end
    arr = Array.new(H) do
        Array.new(W) do
            Col.new(0,0,0,0)
        end
    end
    H.times do |y|
        W.times do |x|
            r, g, b, a, = 0, 0, 0, 0
            for dy in -sigma..sigma do
                for dx in -sigma..sigma do
                    if y + dy < 0 || H <= y + dy || x + dx < 0 || W <= x + dx
                        next
                    end
                    c = CANVAS[l].arr[y + dy][x + dx]
                    k = kernel[dy + sigma][dx + sigma]
                    r += c.r * k
                    g += c.g * k
                    b += c.b * k
                    a += c.a * k
                end
            end
            arr[y][x] = Col.new(r, g, b, a)
        end
    end
    H.times do |y|
        W.times do |x|
            CANVAS[l].arr[y][x] = arr[y][x]
        end
    end
end



def drawImage(name)
    open(name, "wb") do |f|
        f.puts("P6\n" + W.to_s + " " + H.to_s + "\n255")
        $img.each do |a|
            a.each do |p|
                f.write(p.to_a.pack("ccc"))
            end
        end
    end
end


def drawTest()
    CANVAS[4].blend_mode = LIGHTER
    fillCircle(1, Pos.new(W*0.5, H*0.375), (H*0.25).to_i, 1, Col.new(255,183,140,1))
    fillCircle(2, Pos.new(W*0.4, H*0.625), (H*0.25).to_i, 1, Col.new(0,255,0,0.5))
    fillCircle(3, Pos.new(W*0.6, H*0.625), (H*0.25).to_i, 1, Col.new(0,0,255,0.5))
    fillCircle(4, Pos.new(W*0.5, H*0.375), (H*0.12).to_i, 1, Col.new(255,200,200,0.7))
    fillCircle(4, Pos.new(W*0.6, H*0.625), (H*0.12).to_i, 0, Col.new(255,255,255,0.6))
    fillCircle(4, Pos.new(W*0.4, H*0.625), (H*0.12).to_i, 0, Col.new(255,0,0,1))
    # CANVAS[1].blend_mode = LIGHTER
    # fillCircle(1, Pos.new(W*0.3, H*0.25), (H*0.12).to_i, 0, Col.new(255,255,255,1))

    blur(4, 5)
    # blur(1, 15)
end

def drawNightView()

    srand(1)
    300.times do |y|
        W.times do |x|
            ra = rand(50)
            c = Col.new(ra / 2, 50.0 * y / H, (150.0 + ra) * y / H, 1)
            CANVAS[0].arr[y][x] = c
        end
    end
    50.times do |y|
        W.times do |x|
            c = Col.new(0, 37 * (50 - y) / 50, 112 * (50 - y) / 50, 1)
            CANVAS[0].arr[300 + y][x] = c
        end
    end
    H.times do |y|
        200.times do |x|
            CANVAS[1].arr[y][1 + x] = Col.new(10, 10, 10, 1)
            CANVAS[1].arr[y][W - x - 1] = Col.new(10, 10, 10, 1)
        end
    end
    50.times do |x|
        H.times do |y|
            CANVAS[1].arr[y][200 + x] = Col.new(10, 10, 10, 1.0 - 1.0 * x / 50)
            CANVAS[1].arr[y][500 - x] = Col.new(10, 10, 10, 1.0 - 1.0 * x / 50)
        end
    end



    CANVAS[1].blend_mode = NORMAL
    CANVAS[2].blend_mode = NORMAL
    CANVAS[3].blend_mode = LIGHTER
    CANVAS[4].blend_mode = LIGHTER
    CANVAS[5].blend_mode = LIGHTER
    CANVAS[6].blend_mode = LIGHTER
    CANVAS[7].blend_mode = LIGHTER
    CANVAS[8].blend_mode = LIGHTER
    CANVAS[9].blend_mode = LIGHTER

    l1 =6
    fillCircle(l1 + 0, Pos.new(184, 161), 26, 1, Col.new(100,0,90,0.7))
    fillCircle(l1 + 1, Pos.new(185, 160), 21, 1, Col.new(255,200,80,1))
    fillCircle(l1 + 1, Pos.new(185, 160), 18, 1, Col.new(255,255,255,1))

    fillCircle(l1 + 1, Pos.new(227, 189), 20, 1, Col.new(100,0,90,0.7))
    fillCircle(l1 + 1, Pos.new(228, 188), 18, 1, Col.new(255,255,255,1))

    fillCircle(l1 + 1, Pos.new(295, 240), 18, 1, Col.new(255,125,25,0.9))
    # fillCircle(3, Pos.new(295, 240), 18, 1, Col.new(255,255,0,0.3))
    fillCircle(l1 + 1, Pos.new(285, 228), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(285, 228), 18, 1, Col.new(255,255,0,0.1))
    fillCircle(l1 + 1, Pos.new(260, 210), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(260, 210), 18, 1, Col.new(255,255,0,0.2))

    fillCircle(l1 + 1, Pos.new(319, 255), 17, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(319, 255), 17, 1, Col.new(255,200,0,0.1))
    fillCircle(l1 + 1, Pos.new(329, 253), 17, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(329, 253), 17, 1, Col.new(255,200,0,0.2))
    fillCircle(l1 + 1, Pos.new(341, 250), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(341, 250), 18, 1, Col.new(255,200,0,0.2))
    fillCircle(l1 + 1, Pos.new(353, 245), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(353, 245), 18, 1, Col.new(255,200,0,0.2))
    fillCircle(l1 + 1, Pos.new(365, 239), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(365, 239), 18, 1, Col.new(255,200,0,0.2))
    fillCircle(l1 + 1, Pos.new(377, 233), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(377, 233), 18, 1, Col.new(255,200,0,0.2))
    fillCircle(l1 + 1, Pos.new(390, 223), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(390, 223), 18, 1, Col.new(255,200,0,0.2))
    fillCircle(l1 + 1, Pos.new(403, 215), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(403, 215), 18, 1, Col.new(255,200,0,0.2))
    fillCircle(l1 + 1, Pos.new(414, 208), 18, 1, Col.new(255,125,25,0.8))
    fillCircle(l1 + 1, Pos.new(414, 208), 18, 1, Col.new(255,200,0,0.2))

    fillCircle(l1 + 1, Pos.new(433, 195), 19, 1, Col.new(255,200,100,0.95))

    fillCircle(l1 + 1, Pos.new(461, 176), 20, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 2, Pos.new(461, 176), 19, 1, Col.new(255,255,255,1))
    fillCircle(l1 + 0, Pos.new(493, 155), 21, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 1, Pos.new(493, 155), 21, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 2, Pos.new(493, 155), 20, 1, Col.new(255,255,255,1))
    fillCircle(l1 + 0, Pos.new(561, 106), 23, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 0, Pos.new(560, 105), 23, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 1, Pos.new(560, 105), 23, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 2, Pos.new(561, 106), 21, 1, Col.new(255,255,255,1))

    fillCircle(l1 + 0, Pos.new(669, 26), 40, 1, Col.new(200,100,0,0.2))
    fillCircle(l1 + 0, Pos.new(660, 20), 40, 1, Col.new(200,100,0,0.2))
    fillCircle(l1 + 1, Pos.new(666, 22), 22, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 1, Pos.new(669, 26), 24, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 1, Pos.new(670, 30), 22, 1, Col.new(255,150,0,1))
    fillCircle(l1 + 2, Pos.new(666, 23), 18, 1, Col.new(255,255,255,1))
    fillCircle(l1 + 2, Pos.new(668, 26), 20, 1, Col.new(255,255,255,1))
    fillCircle(l1 + 2, Pos.new(670, 29), 18, 1, Col.new(255,255,255,1))

    l2 = 4
    12.times do |i|
        fillCircle(l2 + 0, Pos.new(252, 80 + i * 9), 16, 1, Col.new(0,200,230,0.5))
    end
    srand(2)
    20.times do |i|
        rx = rand(40)
        ry = rand(80)
        fillCircle(l2 + 0, Pos.new(210 + rx, 90 + ry), 16, 1, Col.new(0,200,230,0.3))
        fillCircle(l2 + 0, Pos.new(190 + rx, 15 + ry), 15, 1, Col.new(0,200,230,0.3))
    end
    srand(1)
    20.times do |i|
        rx = rand(40)
        ry = rand(80)
        fillCircle(l2 + 1, Pos.new(210 + rx, 90 + ry), 16, 1, Col.new(0,200,230,0.3))
        fillCircle(l2 + 1, Pos.new(190 + rx, 15 + ry), 15, 1, Col.new(0,200,230,0.3))
    end
    srand(5)
    40.times do |i|
        rx = rand(30)
        ry = rand(100)
        fillCircle(l2 + 2, Pos.new(230 + rx, 70 + ry), 16, 1, Col.new(255,255,255,0.2))
    end


    l3 = 2
    srand(1)
    400.times do |i|
        rx = rand(250)
        ry = rand(370)
        rR = rand(30)
        rr = rand(100)
        rg = rand(100)
        rb = rand(100)
        ra = rand(5) * 1.0 / 10 + 0.3
        fillCircle(l3, Pos.new(rx, ry), rR, 1, Col.new(rr, rg, rb, ra))
    end
    150.times do |i|
        rx = rand(250)
        ry = rand(370)
        rR = rand(30)
        rr = rand(150)
        rg = rand(150)
        rb = rand(150)
        ra = rand(5) * 1.0 / 10 + 0.2
        fillCircle(l3, Pos.new(450 + rx, ry), rR, 1, Col.new(rr + 50, rg, rb, ra))
    end
    srand(2)
    40.times do |i|
        rx = rand(400)
        ry = rand(50)
        rr = rand(50)
        rb = rand(50)
        ra = rand(5) * 1.0 / 10 + 0.3
        fillCircle(l3 + 1, Pos.new(150 + rx, 280 + ry), 20, 1, Col.new(200 + rr, 0, 200 + rb, ra))
    end
    20.times do |i|
        rx = rand(400)
        ry = rand(30)
        ra = rand(5) * 1.0 / 10 + 0.3
        fillCircle(l3 + 1, Pos.new(150 + rx, 260 + ry), 20, 1, Col.new(255, 255, 255, ra))
    end
    srand(3)
    100.times do |i|
        rx = rand(250)
        ry = rand(200)
        rR = rand(30)
        rb = rand(100)
        ra = rand(5) * 1.0 / 10 + 0.1
        fillCircle(l3, Pos.new(450 + rx, 200 + ry), rR, 1, Col.new(150, 150, 150 + rb, ra))
    end

    blur(1, 3)
    blur(l1 + 0, 15)
    blur(l1 + 1, 2)
    blur(l1 + 2, 1)
    blur(l2 + 0, 2)
    blur(l2 + 1, 1)
    blur(l3 + 0, 5)
    blur(l3 + 1, 5)
end

def drawEye()
    H.times do |y|
        W.times do |x|
            CANVAS[0].arr[y][x] = Col.new(50,50,50,1)
        end
    end



    fillCircle(1, Pos.new(W/2, H/2), 100, 1, Col.new(0,0,0,1))
    fillCircle(1, Pos.new(W/2, H/2), 98, 1, Col.new(60,40,110,1))

    fillCircle2(1, Pos.new(W/2, H/2), 96, 1, Col.new(200,80,120,1))
    fillCircle2(1, Pos.new(W/2, H/2), 56, 1, Col.new(60,40,110,1))

    fillTriangle(1, Pos.new(100, 170), Pos.new(62, 190), Pos.new(55, 149), Col.new(60,40,110,1))
    fillTriangle(1, Pos.new(55, 168), Pos.new(62, 190), Pos.new(55, 149), Col.new(60,40,110,1))
    fillTriangle(1, Pos.new(100, 172), Pos.new(100, 145), Pos.new(55, 149), Col.new(60,40,110,1))
    strokeLine(1, Pos.new(55, 149), Pos.new(55, 166), 3, 0, Col.new(60,40,110,1))

    fillTriangle(1, Pos.new(300-100, 170), Pos.new(300-62, 190), Pos.new(300-55, 149), Col.new(60,40,110,1))
    fillTriangle(1, Pos.new(300-55, 168), Pos.new(300-62, 190), Pos.new(300-55, 149), Col.new(60,40,110,1))
    fillTriangle(1, Pos.new(300-100, 172), Pos.new(300-100, 145), Pos.new(300-55, 149), Col.new(60,40,110,1))
    strokeLine(1, Pos.new(300-55, 149), Pos.new(300-55, 166), 3, 0, Col.new(60,40,110,1))


end

def draw()
    # drawTest()
    drawNightView()
    # drawEye()
    blendImage()

    drawImage("image.ppm")
end

draw()

# https://qiita.com/kerupani129/items/4bf75d9f44a5b926df58
# https://qiita.com/kerupani129/items/215b1f973672452f2d2f
# https://qiita.com/UWATechnology/items/9a92f3c1430d5fb5f280