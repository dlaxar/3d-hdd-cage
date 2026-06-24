include <BOSL2/std.scad>
include <BOSL2/hooks.scad>

// As per https://toshiba.semicon-storage.com/us/storage/support/faq/storage-holes.html
// modified for real-world disks to include tolerances

disk_length = 146;
max_thickness = 113.5;

max_wall_thickness = (max_thickness - 101.6) / 2;
wall_thickness = min(max_wall_thickness, 2);

disk_height = 26.5;

disk_width = 102.6;

$fn = 64;


module disk_body() {
    cuboid([disk_width, disk_length, disk_height]) { 
        for(i=[0:$children-1]) {
          children(i); // do each of the shapes that come after us
        }
    };
};


module disk() {
    union() {

        // Disk Body
        disk_body()
        
        
        up(6.35) // A10
        
        // Screws
        {
            A8 = 28.5;
            A9 = 101.6;
            r = 2;
            position(RIGHT + BOTTOM + FRONT) back(A8) xcyl(l=20, r=r, anchor=LEFT);
            position(RIGHT + BOTTOM + FRONT) back(A8 + A9) xcyl(l=20, r=r, anchor=LEFT);
            
            position(LEFT + BOTTOM + FRONT) back(A8) xcyl(l=20, r=r, anchor=RIGHT);
            position(LEFT + BOTTOM + FRONT) back(A8 + A9) xcyl(l=20, r=r, anchor=RIGHT);
        }
    }
};

module bay(rounding=true, backplate=false) {

    rounding_radius = rounding && !backplate ? disk_height/2 : 0;


    attachable(anchor=BOTTOM+FRONT, spin=0, orient=UP, size=[disk_width+2*wall_thickness, disk_length, disk_height+2*wall_thickness]) {

        difference() {

            disk_body() color("red") union() {
                // bottom plate
                position(FRONT + BOTTOM) diff("cutout") {
                    cuboid([disk_width + 2 * wall_thickness, disk_length/2, wall_thickness], anchor=TOP+FRONT)
                    
                        position(BACK + BOTTOM) tag("cutout") zcyl(l=wall_thickness, r=disk_width/2, anchor=BOTTOM);
                }
                
                // top plate
                position(FRONT + TOP) diff("cutout") {
                    cuboid([disk_width + 2 * wall_thickness, disk_length/2, wall_thickness], anchor=BOTTOM+FRONT)
                    
                        position(BACK + BOTTOM) tag("cutout") zcyl(l=wall_thickness, r=disk_width/2, anchor=BOTTOM);
                }
                
                // right plate
                position(RIGHT) cuboid([wall_thickness, disk_length, disk_height + 2*wall_thickness], anchor=LEFT, rounding=rounding_radius, edges=[BACK+TOP, BACK+BOTTOM]);
                
                // left plate
                position(LEFT) cuboid([wall_thickness, disk_length, disk_height + 2*wall_thickness], anchor=RIGHT, rounding=rounding_radius, edges=[BACK+TOP, BACK+BOTTOM]);
                
                if(backplate) {
                    align(BACK) 
                    difference() {
                        cuboid([disk_width + 2*wall_thickness, wall_thickness, disk_height + 2*wall_thickness], anchor=BACK);
                        cuboid([disk_width - 2*wall_thickness, wall_thickness, disk_height - 2*wall_thickness], anchor=BACK);
                        
                    }
                }
                
            }
            
            
            disk();

        }
        children();
    }

}

module front_plates(cage_height=disk_height) {
    z_plate_width = 5;
    x_plate_width = 10;
        
    // front plate 1
    position(FRONT+RIGHT) cuboid([x_plate_width, wall_thickness, cage_height + 2*wall_thickness], anchor=FRONT+LEFT);
    position(FRONT+LEFT) cuboid([x_plate_width, wall_thickness, cage_height + 2*wall_thickness], anchor=FRONT+RIGHT);
    
    // front plate 2
    position(FRONT+BOTTOM) cuboid([disk_width + 2 * wall_thickness, wall_thickness, z_plate_width], anchor=FRONT+TOP);
    position(FRONT+TOP) cuboid([disk_width + 2 * wall_thickness, wall_thickness, z_plate_width], anchor=FRONT+BOTTOM);
    

    // top attachment
    position(FRONT + TOP) ring_hook([30, wall_thickness], 9 - wall_thickness, 7, ir=2, anchor=FRONT+BOTTOM);
    
    // bottom attachments
    xdistribute(spacing=78) {
        position(FRONT + BOTTOM) yrot(180) ring_hook([30, wall_thickness], 9 - wall_thickness, 7, ir=2, anchor=FRONT+BOTTOM);
        position(FRONT + BOTTOM) yrot(180) ring_hook([30, wall_thickness], 9 - wall_thickness, 7, ir=2, anchor=FRONT+BOTTOM);
    }
};


module cage(n_plates = 1, cage_height = 60) {

    bay_height = disk_height + 2 * wall_thickness;
    extra_space = cage_height - n_plates * bay_height;
    bay_padding = n_plates == 1 ? 0 : extra_space / (n_plates - 1);
    bay_translate = bay_height + bay_padding;
    
    echo (bay_padding);
    
    assert(bay_padding >= -wall_thickness, "too many bays for the given space");
        
    dim_x = disk_width+2*wall_thickness;
    dim_y = disk_length;
    dim_z = n_plates == 1 ? bay_height : cage_height;
    
    echo(bay_height, extra_space, bay_padding, bay_translate);

    attachable(anchor=FRONT+BOTTOM, spin=0, orient=UP, size=[dim_x, dim_y, dim_z]) {
    
        // attachable assumes the shape is symetric around the origin, thus we have to make it that
        translate([0, -dim_y/2, -dim_z/2])

        union() {
                
            for(i = [0 : 1 : n_plates - 1]) {

                up(i*bay_translate) bay(rounding=n_plates == 1, backplate=true) {
                
                    // fill gaps with attachments between bays
                    if (i != n_plates-1 && bay_padding > 0) {
                        // right side 2x front and 1x back
                        position(TOP+FRONT+RIGHT) cuboid([10, wall_thickness, bay_padding], anchor=FRONT+BOTTOM+RIGHT);
                        position(TOP+FRONT+RIGHT) cuboid([wall_thickness, 10, bay_padding], anchor=FRONT+BOTTOM+RIGHT);
                        position(TOP+BACK+RIGHT) cuboid([wall_thickness, 10, bay_padding], anchor=BACK+BOTTOM+RIGHT);
                        // left side 2x front and 1x back                        
                        position(TOP+FRONT+LEFT) cuboid([10, wall_thickness, bay_padding], anchor=FRONT+BOTTOM+LEFT);
                        position(TOP+FRONT+LEFT) cuboid([wall_thickness, 10, bay_padding], anchor=FRONT+BOTTOM+LEFT);
                        position(TOP+BACK+LEFT) cuboid([wall_thickness, 10, bay_padding], anchor=BACK+BOTTOM+LEFT);
                    }
                }
            }

        }
        
        children();
    }
};


cage(n_plates=2, cage_height = 59) {
    front_plates(cage_height=60);
};


